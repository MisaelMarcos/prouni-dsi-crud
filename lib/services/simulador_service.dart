import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

const String _defaultApiUrl = String.fromEnvironment(
  'ML_API_URL',
  defaultValue: 'https://prouni-pisi3-ml.onrender.com',
);

class SimulacaoInput {
  const SimulacaoInput({
    required this.idadeReal,
    required this.sexo,
    required this.raca,
    required this.pcd,
    required this.regiao,
    required this.turno,
    required this.areaCurso,
  });

  final int idadeReal;
  final String sexo;
  final String raca;
  final String pcd;
  final String regiao;
  final String turno;
  final String areaCurso;

  Map<String, dynamic> toJson() {
    return {
      'idade_real': idadeReal,
      'sexo': sexo,
      'raca': raca,
      'pcd': pcd,
      'regiao': regiao,
      'turno': turno,
      'area_curso': areaCurso,
    };
  }
}

class FatorInfluencia {
  const FatorInfluencia({
    required this.fator,
    required this.impacto,
    required this.direcao,
    double? impactoPp,
    this.pesoRelativoPct = 0.0,
    this.ativo = true,
  }) : _impactoPp = impactoPp;

  final String fator;
  final double impacto;
  final String direcao;
  final double? _impactoPp;
  final double pesoRelativoPct;
  final bool ativo;

  double get impactoPp => _impactoPp ?? (impacto * 100.0);

  bool get empurraParaIntegral {
    final dir = direcao.trim().toLowerCase();
    if (dir == '+' || dir == 'integral') return true;
    if (dir == '-' || dir == 'parcial') return false;
    return impacto >= 0;
  }

  factory FatorInfluencia.fromJson(Map<String, dynamic> json) {
    final impacto = (json['impacto'] as num?)?.toDouble() ?? 0.0;
    return FatorInfluencia(
      fator: (json['fator'] ?? '').toString(),
      impacto: impacto,
      direcao: (json['direcao'] ?? '+').toString(),
      impactoPp: (json['impacto_pp'] as num?)?.toDouble() ?? (impacto * 100.0),
      pesoRelativoPct: (json['peso_relativo_pct'] as num?)?.toDouble() ?? 0.0,
      ativo: json['ativo'] is bool ? json['ativo'] as bool : true,
    );
  }
}

class CategoriaGlobal {
  const CategoriaGlobal({
    required this.categoria,
    required this.pesoPct,
  });

  final String categoria;
  final double pesoPct;

  factory CategoriaGlobal.fromJson(Map<String, dynamic> json) {
    return CategoriaGlobal(
      categoria: (json['categoria'] ?? '').toString(),
      pesoPct: (json['peso_pct'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class SimulacaoResultado {
  const SimulacaoResultado({
    required this.previsao,
    required this.classeCodigo,
    required this.probabilidadeIntegral,
    required this.probabilidadeParcial,
    required this.valorBase,
    required this.fatores,
    this.resumoExplicacao = '',
    this.somaFavorIntegralPp = 0.0,
    this.somaFavorParcialPp = 0.0,
    this.rankingGlobal = const [],
  });

  final String previsao;
  final int classeCodigo;
  final double probabilidadeIntegral;
  final double probabilidadeParcial;
  final double valorBase;
  final List<FatorInfluencia> fatores;
  final String resumoExplicacao;
  final double somaFavorIntegralPp;
  final double somaFavorParcialPp;
  final List<CategoriaGlobal> rankingGlobal;

  bool get isBolsaIntegral =>
      classeCodigo == 1 || previsao.toLowerCase().contains('integral');

  factory SimulacaoResultado.fromJson(Map<String, dynamic> json) {
    final rawFatores =
        (json['explicacao_shap'] ?? json['fatores']) as List<dynamic>? ??
            const [];
    final rawRanking = json['ranking_global'] as List<dynamic>? ?? const [];
    return SimulacaoResultado(
      previsao: (json['previsao'] ?? '').toString(),
      classeCodigo: (json['classe_codigo'] as num?)?.toInt() ?? 0,
      probabilidadeIntegral:
          (json['probabilidade_integral'] as num?)?.toDouble() ?? 0.0,
      probabilidadeParcial:
          (json['probabilidade_parcial'] as num?)?.toDouble() ?? 0.0,
      valorBase:
          ((json['valor_base_shap'] ?? json['valor_base']) as num?)
                  ?.toDouble() ??
              0.5,
      fatores: rawFatores
          .whereType<Map>()
          .map(
            (item) => FatorInfluencia.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      resumoExplicacao: (json['resumo_explicacao'] ?? '').toString(),
      somaFavorIntegralPp:
          (json['soma_favor_integral_pp'] as num?)?.toDouble() ?? 0.0,
      somaFavorParcialPp:
          (json['soma_favor_parcial_pp'] as num?)?.toDouble() ?? 0.0,
      rankingGlobal: rawRanking
          .whereType<Map>()
          .map(
            (item) => CategoriaGlobal.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}

class SimuladorException implements Exception {
  const SimuladorException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

class SimuladorService {
  SimuladorService({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = _normalizeBaseUrl(baseUrl ?? _defaultApiUrl),
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return 'https://prouni-pisi3-ml.onrender.com';
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Future<SimulacaoResultado> simular(SimulacaoInput input) async {
    final uri = Uri.parse('$baseUrl/predict');
    try {
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(input.toJson()),
          )
          .timeout(const Duration(seconds: 120));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final bodyText = utf8.decode(response.bodyBytes);
        final decoded = jsonDecode(bodyText);
        if (decoded is! Map) {
          throw const SimuladorException(
            'A resposta recebida não está no formato esperado. Tente novamente.',
          );
        }
        return SimulacaoResultado.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }

      throw const SimuladorException(
        'Não foi possível concluir a simulação no momento. Verifique os dados e tente novamente.',
      );
    } on SimuladorException {
      rethrow;
    } on TimeoutException {
      throw const SimuladorException(
        'O serviço de simulação está iniciando e demorou um pouco para responder. Tente novamente em alguns segundos.',
      );
    } on http.ClientException {
      throw const SimuladorException(
        'Não foi possível conectar ao serviço de simulação no momento. Verifique sua conexão e tente novamente.',
      );
    } on FormatException {
      throw const SimuladorException(
        'Não foi possível interpretar o resultado da simulação. Tente novamente.',
      );
    } catch (_) {
      throw const SimuladorException(
        'Serviço de simulação indisponível no momento. Tente novamente em instantes.',
      );
    }
  }

  void dispose() {
    _client.close();
  }
}
