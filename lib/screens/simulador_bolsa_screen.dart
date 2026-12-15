import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/simulador_service.dart';

class SimuladorBolsaScreen extends StatefulWidget {
  const SimuladorBolsaScreen({
    super.key,
    this.service,
  });

  final SimuladorService? service;

  @override
  State<SimuladorBolsaScreen> createState() => _SimuladorBolsaScreenState();
}

class _SimuladorBolsaScreenState extends State<SimuladorBolsaScreen> {
  static const List<MapEntry<String, String>> _regioes = [
    MapEntry('SUDESTE', 'Sudeste'),
    MapEntry('NORDESTE', 'Nordeste'),
    MapEntry('SUL', 'Sul'),
    MapEntry('NORTE', 'Norte'),
    MapEntry('CENTRO-OESTE', 'Centro-Oeste'),
  ];

  static const List<MapEntry<String, String>> _turnos = [
    MapEntry('Noturno', 'Noturno'),
    MapEntry('Matutino', 'Matutino'),
    MapEntry('Vespertino', 'Vespertino'),
    MapEntry('Integral', 'Integral'),
    MapEntry('A Distancia', 'A Distância (EAD)'),
  ];

  static const List<MapEntry<String, String>> _areasCurso = [
    MapEntry('Gestao e Negocios', 'Gestão e Negócios'),
    MapEntry('Saude', 'Saúde'),
    MapEntry('Educacao e Licenciaturas', 'Educação e Licenciaturas'),
    MapEntry('Engenharias', 'Engenharias'),
    MapEntry('Direito', 'Direito'),
    MapEntry('Tecnologia e TI', 'Tecnologia e TI'),
    MapEntry('Outros', 'Outros'),
  ];

  static const List<MapEntry<String, String>> _sexos = [
    MapEntry('F', 'Feminino'),
    MapEntry('M', 'Masculino'),
  ];

  static const List<MapEntry<String, String>> _racas = [
    MapEntry('Branca', 'Branca'),
    MapEntry('Parda', 'Parda'),
    MapEntry('Preta', 'Preta'),
    MapEntry('Amarela', 'Amarela'),
    MapEntry('Indigena', 'Indígena'),
  ];

  static const List<MapEntry<String, String>> _opcoesPcd = [
    MapEntry('nao', 'Não'),
    MapEntry('sim', 'Sim'),
  ];

  late final SimuladorService _service;
  late final bool _ownsService;

  double _idade = 21;
  String _regiao = 'NORDESTE';
  String _turno = 'Noturno';
  String _areaCurso = 'Gestao e Negocios';
  String _sexo = 'F';
  String _raca = 'Parda';
  String _pcd = 'nao';

  bool _carregando = false;
  SimulacaoResultado? _resultado;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? SimuladorService();
  }

  @override
  void dispose() {
    if (_ownsService) {
      _service.dispose();
    }
    super.dispose();
  }

  Future<void> _simular() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    final input = SimulacaoInput(
      idadeReal: _idade.round(),
      sexo: _sexo,
      raca: _raca,
      pcd: _pcd,
      regiao: _regiao,
      turno: _turno,
      areaCurso: _areaCurso,
    );

    try {
      final resultado = await _service.simular(input);
      if (!mounted) return;
      setState(() {
        _resultado = resultado;
        _carregando = false;
      });
    } on SimuladorException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.mensagem;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro =
            'Não foi possível concluir a simulação agora. Tente novamente em instantes.';
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Simulador de Bolsa',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _IntroCard(),
                  const SizedBox(height: 16),
                  _PerfilFormCard(
                    idade: _idade,
                    regiao: _regiao,
                    turno: _turno,
                    areaCurso: _areaCurso,
                    sexo: _sexo,
                    raca: _raca,
                    pcd: _pcd,
                    regioes: _regioes,
                    turnos: _turnos,
                    areasCurso: _areasCurso,
                    sexos: _sexos,
                    racas: _racas,
                    opcoesPcd: _opcoesPcd,
                    carregando: _carregando,
                    onIdadeChanged: (value) => setState(() => _idade = value),
                    onRegiaoChanged: (value) =>
                        setState(() => _regiao = value),
                    onTurnoChanged: (value) => setState(() => _turno = value),
                    onAreaCursoChanged: (value) =>
                        setState(() => _areaCurso = value),
                    onSexoChanged: (value) => setState(() => _sexo = value),
                    onRacaChanged: (value) => setState(() => _raca = value),
                    onPcdChanged: (value) => setState(() => _pcd = value),
                    onSimular: _simular,
                  ),
                  if (_erro != null) ...[
                    const SizedBox(height: 16),
                    _ErroSimulacaoCard(
                      mensagem: _erro!,
                      onTentarNovamente: _carregando ? null : _simular,
                    ),
                  ],
                  if (_resultado != null) ...[
                    const SizedBox(height: 16),
                    _ResultadoCard(resultado: _resultado!),
                    if (_resultado!.rankingGlobal.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _RankingGlobalCard(ranking: _resultado!.rankingGlobal),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0B3D91).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.auto_graph_rounded,
                color: Color(0xFF0B3D91),
                size: 26,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simulação de Perfil do Candidato',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Ajuste o perfil abaixo para estimar a chance de Bolsa Integral (100%) ou Bolsa Parcial (50%) e ver quais fatores mais pesaram no resultado.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PerfilFormCard extends StatelessWidget {
  const _PerfilFormCard({
    required this.idade,
    required this.regiao,
    required this.turno,
    required this.areaCurso,
    required this.sexo,
    required this.raca,
    required this.pcd,
    required this.regioes,
    required this.turnos,
    required this.areasCurso,
    required this.sexos,
    required this.racas,
    required this.opcoesPcd,
    required this.carregando,
    required this.onIdadeChanged,
    required this.onRegiaoChanged,
    required this.onTurnoChanged,
    required this.onAreaCursoChanged,
    required this.onSexoChanged,
    required this.onRacaChanged,
    required this.onPcdChanged,
    required this.onSimular,
  });

  final double idade;
  final String regiao;
  final String turno;
  final String areaCurso;
  final String sexo;
  final String raca;
  final String pcd;
  final List<MapEntry<String, String>> regioes;
  final List<MapEntry<String, String>> turnos;
  final List<MapEntry<String, String>> areasCurso;
  final List<MapEntry<String, String>> sexos;
  final List<MapEntry<String, String>> racas;
  final List<MapEntry<String, String>> opcoesPcd;
  final bool carregando;
  final ValueChanged<double> onIdadeChanged;
  final ValueChanged<String> onRegiaoChanged;
  final ValueChanged<String> onTurnoChanged;
  final ValueChanged<String> onAreaCursoChanged;
  final ValueChanged<String> onSexoChanged;
  final ValueChanged<String> onRacaChanged;
  final ValueChanged<String> onPcdChanged;
  final VoidCallback onSimular;

  Widget _buildDropdown({
    required String label,
    required String initialValue,
    required List<MapEntry<String, String>> items,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: initialValue,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items
          .map(
            (entry) => DropdownMenuItem<String>(
              value: entry.key,
              child: Text(
                entry.value,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: carregando
          ? null
          : (value) {
              if (value != null) {
                onChanged(value);
              }
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final idadeInt = idade.round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Dados do Perfil',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Idade',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B3D91).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$idadeInt anos',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B3D91),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: idade,
                    min: 16,
                    max: 68,
                    divisions: 52,
                    label: '$idadeInt anos',
                    onChanged: carregando ? null : onIdadeChanged,
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '16 anos',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      Text(
                        '68 anos',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns = constraints.maxWidth >= 600;
                final fields = [
                  _buildDropdown(
                    label: 'Região',
                    initialValue: regiao,
                    items: regioes,
                    onChanged: onRegiaoChanged,
                  ),
                  _buildDropdown(
                    label: 'Turno / Modalidade',
                    initialValue: turno,
                    items: turnos,
                    onChanged: onTurnoChanged,
                  ),
                  _buildDropdown(
                    label: 'Área do Curso',
                    initialValue: areaCurso,
                    items: areasCurso,
                    onChanged: onAreaCursoChanged,
                  ),
                  _buildDropdown(
                    label: 'Sexo',
                    initialValue: sexo,
                    items: sexos,
                    onChanged: onSexoChanged,
                  ),
                  _buildDropdown(
                    label: 'Raça / Cor',
                    initialValue: raca,
                    items: racas,
                    onChanged: onRacaChanged,
                  ),
                  _buildDropdown(
                    label: 'Pessoa com Deficiência',
                    initialValue: pcd,
                    items: opcoesPcd,
                    onChanged: onPcdChanged,
                  ),
                ];

                if (!twoColumns) {
                  return Column(
                    children: [
                      for (var i = 0; i < fields.length; i++) ...[
                        fields[i],
                        if (i < fields.length - 1) const SizedBox(height: 14),
                      ],
                    ],
                  );
                }

                const spacing = 14.0;
                final itemWidth = (constraints.maxWidth - spacing) / 2;
                return Wrap(
                  spacing: spacing,
                  runSpacing: 14,
                  children: [
                    for (final field in fields)
                      SizedBox(width: itemWidth, child: field),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: carregando ? null : onSimular,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: carregando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded, size: 22),
                  label: Text(
                    carregando ? 'Calculando estimativa...' : 'Simular Resultado',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErroSimulacaoCard extends StatelessWidget {
  const _ErroSimulacaoCard({
    required this.mensagem,
    required this.onTentarNovamente,
  });

  final String mensagem;
  final VoidCallback? onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFEF2F2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFFECACA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: Colors.red.shade700,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Não foi possível simular agora',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.red.shade900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mensagem,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: Colors.red.shade800,
                    ),
                  ),
                  if (onTentarNovamente != null) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: onTentarNovamente,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Tentar novamente'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultadoCard extends StatelessWidget {
  const _ResultadoCard({required this.resultado});

  final SimulacaoResultado resultado;

  static String _formatarNumeroPt(double valor) {
    return valor.toStringAsFixed(1).replaceAll('.', ',');
  }

  static String _formatarPorcentagem(double valorNormalizado) {
    final pct = (valorNormalizado * 100).clamp(0.0, 100.0);
    return '${_formatarNumeroPt(pct)}%';
  }

  static String _formatarPorcentagemCompacta(double valorNormalizado) {
    final pct = (valorNormalizado * 100).clamp(0.0, 100.0);
    if ((pct - pct.roundToDouble()).abs() < 0.05) {
      return '${pct.round()}%';
    }
    return '${_formatarNumeroPt(pct)}%';
  }

  @override
  Widget build(BuildContext context) {
    final isScale100 = resultado.probabilidadeIntegral > 1.0 ||
        resultado.probabilidadeParcial > 1.0;

    final probIntegral = isScale100
        ? (resultado.probabilidadeIntegral / 100.0).clamp(0.0, 1.0)
        : resultado.probabilidadeIntegral.clamp(0.0, 1.0);
    final probParcial = isScale100
        ? (resultado.probabilidadeParcial / 100.0).clamp(0.0, 1.0)
        : resultado.probabilidadeParcial.clamp(0.0, 1.0);

    final baseNormalizada = resultado.valorBase > 1.0
        ? (resultado.valorBase / 100.0).clamp(0.0, 1.0)
        : resultado.valorBase.clamp(0.0, 1.0);

    final isIntegral = resultado.isBolsaIntegral;
    final bannerBg =
        isIntegral ? const Color(0xFFECFDF5) : const Color(0xFFFFF7ED);
    final bannerBorder =
        isIntegral ? const Color(0xFFA7F3D0) : const Color(0xFFFED7AA);
    final bannerAccent =
        isIntegral ? const Color(0xFF15803D) : const Color(0xFFEA580C);
    final tituloVeredito =
        isIntegral ? 'Bolsa Integral (100%)' : 'Bolsa Parcial (50%)';
    final subtituloVeredito = isIntegral
        ? 'Perfil com maior tendência à concessão de bolsa integral.'
        : 'Perfil com maior tendência à concessão de bolsa parcial (50%).';

    final fatoresOrdenados = [...resultado.fatores]
      ..sort((a, b) => b.impactoPp.abs().compareTo(a.impactoPp.abs()));
    final topFatores = fatoresOrdenados.take(8).toList();
    final totalImpactoPp = resultado.fatores.fold<double>(
      0.0,
      (sum, f) => sum + f.impactoPp.abs(),
    );

    final resumoTexto = resultado.resumoExplicacao.trim().isNotEmpty
        ? resultado.resumoExplicacao.trim()
        : 'Confira abaixo os fatores que mais influenciaram a estimativa para este perfil.';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Resultado da Simulação',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 560;

                final donutSection = Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ProbabilidadeDonutChart(
                      probIntegral: probIntegral,
                      probParcial: probParcial,
                      isIntegral: isIntegral,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _LegendDot(
                          color: const Color(0xFF16A34A),
                          label:
                              'Integral ${_formatarPorcentagem(probIntegral)}',
                        ),
                        _LegendDot(
                          color: const Color(0xFFEA580C),
                          label: 'Parcial ${_formatarPorcentagem(probParcial)}',
                        ),
                      ],
                    ),
                  ],
                );

                final summarySection = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: bannerBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: bannerBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: bannerAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isIntegral
                                  ? Icons.verified_rounded
                                  : Icons.percent_rounded,
                              color: bannerAccent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tituloVeredito,
                                  style: TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                    color: bannerAccent,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  subtituloVeredito,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ResumoAnaliseBox(resumo: resumoTexto),
                    const SizedBox(height: 10),
                    _ResumoPontosStrip(
                      baseTexto:
                          'Base ${_formatarPorcentagemCompacta(baseNormalizada)}',
                      favorIntegralTexto:
                          '+${_formatarNumeroPt(resultado.somaFavorIntegralPp.abs())} p.p.',
                      favorParcialTexto:
                          '-${_formatarNumeroPt(resultado.somaFavorParcialPp.abs())} p.p.',
                    ),
                  ],
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 210,
                        child: Center(child: donutSection),
                      ),
                      const SizedBox(width: 20),
                      Expanded(child: summarySection),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: donutSection),
                    const SizedBox(height: 16),
                    summarySection,
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const SizedBox(height: 20),
            const Text(
              'Impacto de cada fator na previsão',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Principais características deste perfil e quanto cada uma desloca a estimativa.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 14),
            if (topFatores.isEmpty)
              const Text(
                'Nenhum fator detalhado foi retornado para este perfil.',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              )
            else
              _GraficoDivergenteFatores(
                fatores: topFatores,
                totalImpactoPp: totalImpactoPp,
              ),
          ],
        ),
      ),
    );
  }
}

class _ProbabilidadeDonutChart extends StatelessWidget {
  const _ProbabilidadeDonutChart({
    required this.probIntegral,
    required this.probParcial,
    required this.isIntegral,
  });

  final double probIntegral;
  final double probParcial;
  final bool isIntegral;

  @override
  Widget build(BuildContext context) {
    final winningPct = (isIntegral ? probIntegral : probParcial) * 100.0;
    final pctTexto =
        '${winningPct.clamp(0.0, 100.0).toStringAsFixed(1).replaceAll('.', ',')}%';
    final shortLabel = isIntegral ? 'Integral' : 'Parcial';
    final accentColor =
        isIntegral ? const Color(0xFF15803D) : const Color(0xFFEA580C);

    return SizedBox(
      width: 136,
      height: 136,
      child: CustomPaint(
        painter: _ProbabilidadeDonutPainter(
          probIntegral: probIntegral,
          probParcial: probParcial,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                pctTexto,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                shortLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProbabilidadeDonutPainter extends CustomPainter {
  const _ProbabilidadeDonutPainter({
    required this.probIntegral,
    required this.probParcial,
  });

  final double probIntegral;
  final double probParcial;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    final total = probIntegral + probParcial;
    final fracIntegral =
        total > 0 ? (probIntegral / total).clamp(0.0, 1.0) : 0.5;
    final fracParcial = (1.0 - fracIntegral).clamp(0.0, 1.0);

    final integralPaint = Paint()
      ..color = const Color(0xFF16A34A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final parcialPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (fracIntegral >= 0.995) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, integralPaint);
      return;
    }

    if (fracParcial >= 0.995) {
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, parcialPaint);
      return;
    }

    const fullCircle = math.pi * 2;
    final rawIntegral = fracIntegral * fullCircle;
    final rawParcial = fracParcial * fullCircle;
    final gap = math.min(0.24, math.min(rawIntegral, rawParcial) * 0.45);
    final integralSweep = math.max(0.02, rawIntegral - gap);
    final parcialSweep = math.max(0.02, rawParcial - gap);

    final startIntegral = -math.pi / 2 + gap / 2;
    final startParcial = startIntegral + integralSweep + gap;

    canvas.drawArc(rect, startIntegral, integralSweep, false, integralPaint);
    canvas.drawArc(rect, startParcial, parcialSweep, false, parcialPaint);
  }

  @override
  bool shouldRepaint(covariant _ProbabilidadeDonutPainter oldDelegate) {
    return oldDelegate.probIntegral != probIntegral ||
        oldDelegate.probParcial != probParcial;
  }
}

class _ResumoPontosStrip extends StatelessWidget {
  const _ResumoPontosStrip({
    required this.baseTexto,
    required this.favorIntegralTexto,
    required this.favorParcialTexto,
  });

  final String baseTexto;
  final String favorIntegralTexto;
  final String favorParcialTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            baseTexto,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF475569),
            ),
          ),
          const Text(
            '|',
            style: TextStyle(fontSize: 12.5, color: Color(0xFFCBD5E1)),
          ),
          Text(
            favorIntegralTexto,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF15803D),
            ),
          ),
          const Text(
            '|',
            style: TextStyle(fontSize: 12.5, color: Color(0xFFCBD5E1)),
          ),
          Text(
            favorParcialTexto,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFFEA580C),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumoAnaliseBox extends StatelessWidget {
  const _ResumoAnaliseBox({required this.resumo});

  final String resumo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFF0B3D91).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.lightbulb_outline,
              color: Color(0xFF0B3D91),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Resumo da Análise',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B3D91),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  resumo,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
      ],
    );
  }
}

class _GraficoDivergenteFatores extends StatelessWidget {
  const _GraficoDivergenteFatores({
    required this.fatores,
    required this.totalImpactoPp,
  });

  final List<FatorInfluencia> fatores;
  final double totalImpactoPp;

  static String _formatarPt(double valor) {
    return valor.toStringAsFixed(1).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final maxAbsPp = fatores.fold<double>(
      0.0,
      (prev, f) => math.max(prev, f.impactoPp.abs()),
    );
    final maxScaleTexto = _formatarPt(maxAbsPp);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 560;
        const labelColumnWidth = 210.0;
        const columnGap = 12.0;

        const headerBar = _DivergenteAxisHeader();
        final footerBar = _DivergenteScaleFooter(maxScaleTexto: maxScaleTexto);

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isWide)
                Row(
                  children: [
                    const SizedBox(width: labelColumnWidth + columnGap),
                    Expanded(child: headerBar),
                  ],
                )
              else
                headerBar,
              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 8),
              for (var i = 0; i < fatores.length; i++) ...[
                _DivergenteFatorRow(
                  rank: i + 1,
                  fator: fatores[i],
                  maxAbsPp: maxAbsPp,
                  totalImpactoPp: totalImpactoPp,
                  isWide: isWide,
                  labelColumnWidth: labelColumnWidth,
                  columnGap: columnGap,
                ),
                if (i < fatores.length - 1) ...[
                  const SizedBox(height: 6),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 6),
                ],
              ],
              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 8),
              if (isWide)
                Row(
                  children: [
                    const SizedBox(width: labelColumnWidth + columnGap),
                    Expanded(child: footerBar),
                  ],
                )
              else
                footerBar,
            ],
          ),
        );
      },
    );
  }
}

class _DivergenteAxisHeader extends StatelessWidget {
  const _DivergenteAxisHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Text(
            '← Favorece Bolsa Parcial',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFFEA580C),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '0',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Expanded(
          child: Text(
            'Favorece Bolsa Integral →',
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF16A34A),
            ),
          ),
        ),
      ],
    );
  }
}

class _DivergenteScaleFooter extends StatelessWidget {
  const _DivergenteScaleFooter({required this.maxScaleTexto});

  final String maxScaleTexto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '-$maxScaleTexto p.p.',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF94A3B8),
            ),
          ),
        ),
        const Text(
          '0',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF64748B),
          ),
        ),
        Expanded(
          child: Text(
            '+$maxScaleTexto p.p.',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF94A3B8),
            ),
          ),
        ),
      ],
    );
  }
}

class _DivergenteFatorRow extends StatelessWidget {
  const _DivergenteFatorRow({
    required this.rank,
    required this.fator,
    required this.maxAbsPp,
    required this.totalImpactoPp,
    required this.isWide,
    required this.labelColumnWidth,
    required this.columnGap,
  });

  final int rank;
  final FatorInfluencia fator;
  final double maxAbsPp;
  final double totalImpactoPp;
  final bool isWide;
  final double labelColumnWidth;
  final double columnGap;

  @override
  Widget build(BuildContext context) {
    final isNegativo = !fator.empurraParaIntegral || fator.impactoPp < 0;
    final absPp = fator.impactoPp.abs();
    final signedPp = isNegativo ? -absPp : absPp;
    final ratio = maxAbsPp > 0 ? (absPp / maxAbsPp).clamp(0.0, 1.0) : 0.0;

    final pesoPct = fator.pesoRelativoPct > 0
        ? fator.pesoRelativoPct
        : (totalImpactoPp > 0 ? (absPp / totalImpactoPp) * 100.0 : 0.0);
    final pesoLabel = '${pesoPct.toStringAsFixed(1).replaceAll('.', ',')}%';
    final impactoLabel =
        '${signedPp < 0 ? '-' : '+'}${absPp.toStringAsFixed(1).replaceAll('.', ',')} p.p.';

    final labelWidget = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            '#$rank ${fator.fator}',
            maxLines: isWide ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            pesoLabel,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF475569),
            ),
          ),
        ),
      ],
    );

    final trackWidget = _DivergenteBarTrack(
      isNegativo: isNegativo,
      ratio: ratio,
      impactoLabel: impactoLabel,
    );

    if (isWide) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: labelColumnWidth, child: labelWidget),
            SizedBox(width: columnGap),
            Expanded(child: trackWidget),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          labelWidget,
          const SizedBox(height: 6),
          trackWidget,
        ],
      ),
    );
  }
}

class _DivergenteBarTrack extends StatelessWidget {
  const _DivergenteBarTrack({
    required this.isNegativo,
    required this.ratio,
    required this.impactoLabel,
  });

  final bool isNegativo;
  final double ratio;
  final String impactoLabel;

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFEA580C);
    const green = Color(0xFF16A34A);

    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (!isNegativo) return const SizedBox.shrink();
                final halfWidth = constraints.maxWidth;
                final labelSpace = math.min(66.0, halfWidth * 0.48);
                final maxBar = math.max(6.0, halfWidth - labelSpace - 6);
                final barWidth =
                    ratio > 0 ? math.max(4.0, ratio * maxBar) : 0.0;

                return Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          impactoLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: orange,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        width: barWidth,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: orange,
                          borderRadius: BorderRadius.horizontal(
                            left: Radius.circular(5),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            width: 1.5,
            height: 28,
            color: const Color(0xFF94A3B8),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (isNegativo) return const SizedBox.shrink();
                final halfWidth = constraints.maxWidth;
                final labelSpace = math.min(66.0, halfWidth * 0.48);
                final maxBar = math.max(6.0, halfWidth - labelSpace - 6);
                final barWidth =
                    ratio > 0 ? math.max(4.0, ratio * maxBar) : 0.0;

                return Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: barWidth,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: green,
                          borderRadius: BorderRadius.horizontal(
                            right: Radius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          impactoLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: green,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RankingGlobalCard extends StatelessWidget {
  const _RankingGlobalCard({required this.ranking});

  final List<CategoriaGlobal> ranking;

  static const List<Color> _segmentColors = [
    Color(0xFF0B3D91),
    Color(0xFF00897B),
    Color(0xFF5C6BC0),
    Color(0xFFF59E0B),
    Color(0xFF64748B),
  ];

  static String _formatarPct(double valor) {
    return '${valor.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  @override
  Widget build(BuildContext context) {
    final totalPeso = ranking.fold<double>(
      0.0,
      (sum, item) => sum + math.max(0.0, item.pesoPct),
    );
    final lastPositiveIndex = ranking.lastIndexWhere((item) => item.pesoPct > 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B3D91).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.bar_chart_rounded,
                    color: Color(0xFF0B3D91),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pesos Gerais no Histórico do Prouni',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Importância média de cada categoria no histórico completo.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 26,
                child: totalPeso <= 0
                    ? Container(color: const Color(0xFFE2E8F0))
                    : Row(
                        children: [
                          for (var i = 0; i < ranking.length; i++)
                            if (ranking[i].pesoPct > 0)
                              Expanded(
                                flex: math.max(
                                  1,
                                  (ranking[i].pesoPct * 10).round(),
                                ),
                                child: Tooltip(
                                  message:
                                      '${ranking[i].categoria} (${_formatarPct(ranking[i].pesoPct)})',
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: _segmentColors[
                                          i % _segmentColors.length],
                                      border: i < lastPositiveIndex
                                          ? const Border(
                                              right: BorderSide(
                                                color: Colors.white,
                                                width: 1.5,
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                for (var i = 0; i < ranking.length; i++)
                  _LegendDot(
                    color: _segmentColors[i % _segmentColors.length],
                    label:
                        '${ranking[i].categoria} (${_formatarPct(ranking[i].pesoPct)})',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
