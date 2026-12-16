import 'opcao_curso.dart';

class InscricaoProuni {
  InscricaoProuni({
    this.id,
    required this.nomeCandidato,
    required this.cpf,
    required this.notaEnem,
    required this.rendaFamiliar,
    required this.sexo,
    required this.raca,
    required this.uf,
    this.anoConcessao = 2019,
    this.fotoUrl,
    DateTime? criadoEm,
    List<OpcaoCurso> opcoesCurso = const [],
  })  : criadoEm = criadoEm ?? DateTime.now(),
        opcoesCurso = List<OpcaoCurso>.unmodifiable(opcoesCurso);

  static const List<String> sexosDisponiveis = ['F', 'M'];

  static const List<String> racasDisponiveis = [
    'Branca',
    'Parda',
    'Preta',
    'Amarela',
    'Indigena',
    'Nao Informada',
  ];

  static const List<String> ufsDisponiveis = [
    'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO',
    'MA', 'MT', 'MS', 'MG', 'PA', 'PB', 'PR', 'PE', 'PI',
    'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO',
  ];

  static const double salarioMinimoReferencia2021 = 1100.0;
  static const double limiteBolsaIntegral = 1.5 * salarioMinimoReferencia2021;
  static const double limiteBolsaParcial = 3.0 * salarioMinimoReferencia2021;

  final String? id;
  final String nomeCandidato;
  final String cpf;
  final double notaEnem;
  final double rendaFamiliar;
  final String sexo;
  final String raca;
  final String uf;
  final int anoConcessao;
  final String? fotoUrl;
  final DateTime criadoEm;
  final List<OpcaoCurso> opcoesCurso;

  String get elegibilidadeBolsa {
    if (rendaFamiliar <= limiteBolsaIntegral) {
      return 'Elegível: Bolsa Integral (100%)';
    }
    if (rendaFamiliar <= limiteBolsaParcial) {
      return 'Elegível: Bolsa Parcial (50%)';
    }
    return 'Acima do limite de renda';
  }

  Map<String, dynamic> toMap({bool includeOpcoes = false}) {
    return {
      if (id != null) 'id': id,
      'nomeCandidato': nomeCandidato,
      'cpf': cpf,
      'notaEnem': notaEnem,
      'rendaFamiliar': rendaFamiliar,
      'sexo': sexo,
      'raca': raca,
      'uf': uf,
      'anoConcessao': anoConcessao,
      'fotoUrl': fotoUrl,
      'criadoEm': criadoEm.toUtc().toIso8601String(),
      if (includeOpcoes)
        'opcoesCurso': opcoesCurso.map((opcao) => opcao.toMap()).toList(),
    };
  }

  factory InscricaoProuni.fromMap(
    Map<String, dynamic> map, {
    String? id,
    List<OpcaoCurso>? opcoesCurso,
  }) {
    final rawCriadoEm = map['criadoEm'];
    DateTime parsedCriadoEm;
    if (rawCriadoEm is DateTime) {
      parsedCriadoEm = rawCriadoEm;
    } else if (rawCriadoEm is String) {
      parsedCriadoEm = DateTime.tryParse(rawCriadoEm) ?? DateTime.now();
    } else if (rawCriadoEm is int) {
      parsedCriadoEm = DateTime.fromMillisecondsSinceEpoch(rawCriadoEm);
    } else {
      parsedCriadoEm = DateTime.now();
    }

    final List<OpcaoCurso> resolvedOpcoes;
    if (opcoesCurso != null) {
      resolvedOpcoes = opcoesCurso;
    } else if (map['opcoesCurso'] is List) {
      resolvedOpcoes = (map['opcoesCurso'] as List)
          .whereType<Map>()
          .map((item) => OpcaoCurso.fromMap(Map<String, dynamic>.from(item)))
          .toList();
    } else {
      resolvedOpcoes = const [];
    }

    final rawFotoUrl = map['fotoUrl'] as String?;
    final normalizedFotoUrl =
        (rawFotoUrl != null && rawFotoUrl.trim().isNotEmpty)
            ? rawFotoUrl.trim()
            : null;

    return InscricaoProuni(
      id: id ?? map['id'] as String?,
      nomeCandidato: map['nomeCandidato'] as String? ?? '',
      cpf: map['cpf'] as String? ?? '',
      notaEnem: (map['notaEnem'] as num?)?.toDouble() ?? 0.0,
      rendaFamiliar: (map['rendaFamiliar'] as num?)?.toDouble() ?? 0.0,
      sexo: map['sexo'] as String? ?? 'F',
      raca: map['raca'] as String? ?? 'Nao Informada',
      uf: map['uf'] as String? ?? 'PE',
      anoConcessao: (map['anoConcessao'] as num?)?.toInt() ?? 2019,
      fotoUrl: normalizedFotoUrl,
      criadoEm: parsedCriadoEm,
      opcoesCurso: resolvedOpcoes,
    );
  }

  InscricaoProuni copyWith({
    String? id,
    String? nomeCandidato,
    String? cpf,
    double? notaEnem,
    double? rendaFamiliar,
    String? sexo,
    String? raca,
    String? uf,
    int? anoConcessao,
    String? fotoUrl,
    bool clearFotoUrl = false,
    DateTime? criadoEm,
    List<OpcaoCurso>? opcoesCurso,
  }) {
    return InscricaoProuni(
      id: id ?? this.id,
      nomeCandidato: nomeCandidato ?? this.nomeCandidato,
      cpf: cpf ?? this.cpf,
      notaEnem: notaEnem ?? this.notaEnem,
      rendaFamiliar: rendaFamiliar ?? this.rendaFamiliar,
      sexo: sexo ?? this.sexo,
      raca: raca ?? this.raca,
      uf: uf ?? this.uf,
      anoConcessao: anoConcessao ?? this.anoConcessao,
      fotoUrl: clearFotoUrl ? null : (fotoUrl ?? this.fotoUrl),
      criadoEm: criadoEm ?? this.criadoEm,
      opcoesCurso: opcoesCurso ?? this.opcoesCurso,
    );
  }
}
