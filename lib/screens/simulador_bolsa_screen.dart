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
        isIntegral ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF);
    final bannerBorder =
        isIntegral ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE);
    final bannerAccent =
        isIntegral ? const Color(0xFF15803D) : const Color(0xFF1D4ED8);
    final tituloVeredito =
        isIntegral ? 'Bolsa Integral (100%)' : 'Bolsa Parcial (50%)';
    final subtituloVeredito = isIntegral
        ? 'Perfil com maior tendência à concessão de bolsa integral.'
        : 'Perfil com maior tendência à concessão de bolsa parcial (50%).';

    final topFatores = resultado.fatores.take(8).toList();
    final totalImpactoPp = resultado.fatores.fold<double>(
      0.0,
      (sum, f) => sum + f.impactoPp.abs(),
    );
    final maxImpactoPp = topFatores.fold<double>(
      0.0,
      (prev, f) => math.max(prev, f.impactoPp.abs()),
    );
    final maxPeso = topFatores.fold<double>(
      0.0,
      (prev, f) => math.max(prev, f.pesoRelativoPct),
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
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: bannerBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: bannerBorder),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: bannerAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isIntegral
                          ? Icons.verified_rounded
                          : Icons.percent_rounded,
                      color: bannerAccent,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resultado estimado',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: bannerAccent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tituloVeredito,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: bannerAccent,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtituloVeredito,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _ProbabilityBar(
              label: 'Bolsa Integral (100%)',
              percentText: _formatarPorcentagem(probIntegral),
              value: probIntegral,
              color: const Color(0xFF16A34A),
            ),
            const SizedBox(height: 12),
            _ProbabilityBar(
              label: 'Bolsa Parcial 50%',
              percentText: _formatarPorcentagem(probParcial),
              value: probParcial,
              color: const Color(0xFF2563EB),
            ),
            const SizedBox(height: 20),
            _ResumoAnaliseBox(resumo: resumoTexto),
            const SizedBox(height: 20),
            const Text(
              'Composição da Pontuação',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _StatPill(
                  label: 'Base inicial',
                  value: _formatarPorcentagem(baseNormalizada),
                  backgroundColor: const Color(0xFFF8FAFC),
                  borderColor: const Color(0xFFCBD5E1),
                  textColor: const Color(0xFF334155),
                ),
                _StatPill(
                  label: 'A favor de Integral',
                  value:
                      '+${_formatarNumeroPt(resultado.somaFavorIntegralPp.abs())} p.p.',
                  backgroundColor: const Color(0xFFF0FDF4),
                  borderColor: const Color(0xFFBBF7D0),
                  textColor: const Color(0xFF15803D),
                ),
                _StatPill(
                  label: 'A favor de Parcial',
                  value:
                      '-${_formatarNumeroPt(resultado.somaFavorParcialPp.abs())} p.p.',
                  backgroundColor: const Color(0xFFFFF7ED),
                  borderColor: const Color(0xFFFED7AA),
                  textColor: const Color(0xFFEA580C),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const SizedBox(height: 20),
            const Text(
              'Pesos Mais Significativos Neste Perfil',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Os 8 fatores que mais pesaram na estimativa para este perfil.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 10),
            const Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _LegendDot(
                  color: Color(0xFF16A34A),
                  label: 'Favorece Integral',
                ),
                _LegendDot(
                  color: Color(0xFFEA580C),
                  label: 'Favorece Parcial',
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (topFatores.isEmpty)
              const Text(
                'Nenhum fator detalhado foi retornado para este perfil.',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < topFatores.length; i++) ...[
                    _FatorBarRow(
                      rank: i + 1,
                      fator: topFatores[i],
                      maxPeso: maxPeso,
                      maxImpactoPp: maxImpactoPp,
                      totalImpactoPp: totalImpactoPp,
                    ),
                    if (i < topFatores.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ),
          ],
        ),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0B3D91).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_outline,
              color: Color(0xFF0B3D91),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Resumo da Análise',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B3D91),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  resumo,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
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

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  final String label;
  final String value;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProbabilityBar extends StatelessWidget {
  const _ProbabilityBar({
    required this.label,
    required this.percentText,
    required this.value,
    required this.color,
  });

  final String label;
  final String percentText;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
            Text(
              percentText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 10,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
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
            color: Color(0xFF475569),
          ),
        ),
      ],
    );
  }
}

class _FatorBarRow extends StatelessWidget {
  const _FatorBarRow({
    required this.rank,
    required this.fator,
    required this.maxPeso,
    required this.maxImpactoPp,
    required this.totalImpactoPp,
  });

  final int rank;
  final FatorInfluencia fator;
  final double maxPeso;
  final double maxImpactoPp;
  final double totalImpactoPp;

  @override
  Widget build(BuildContext context) {
    final isIntegral = fator.empurraParaIntegral;
    final accentColor =
        isIntegral ? const Color(0xFF16A34A) : const Color(0xFFEA580C);
    final chipBg =
        isIntegral ? const Color(0xFFDCFCE7) : const Color(0xFFFFEDD5);
    final chipTextColor =
        isIntegral ? const Color(0xFF15803D) : const Color(0xFFC2410C);
    final bgTint =
        isIntegral ? const Color(0xFFF0FDF4) : const Color(0xFFFFF7ED);

    final pesoPct = fator.pesoRelativoPct > 0
        ? fator.pesoRelativoPct
        : (totalImpactoPp > 0
            ? (fator.impactoPp.abs() / totalImpactoPp) * 100.0
            : 0.0);

    final fraction = maxPeso > 0
        ? (pesoPct / maxPeso).clamp(0.05, 1.0)
        : (maxImpactoPp > 0
            ? (fator.impactoPp.abs() / maxImpactoPp).clamp(0.05, 1.0)
            : 0.0);

    final sinal = isIntegral ? '+' : '-';
    final impactoLabel =
        '$sinal${fator.impactoPp.abs().toStringAsFixed(1).replaceAll('.', ',')} p.p.';
    final pesoLabel =
        '${pesoPct.toStringAsFixed(1).replaceAll('.', ',')}% do peso';
    final direcaoLabel =
        isIntegral ? 'Favorece Integral' : 'Favorece Parcial';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '#$rank',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  fator.fator,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  direcaoLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: chipTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                pesoLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
              Text(
                impactoLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.85),
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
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

  @override
  Widget build(BuildContext context) {
    final maxPeso = ranking.fold<double>(
      0.0,
      (prev, item) => math.max(prev, item.pesoPct),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.bar_chart_rounded,
              color: Color(0xFF2563EB),
              size: 22,
            ),
          ),
          title: const Text(
            'Pesos Gerais no Histórico do Prouni',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          subtitle: const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text(
              'Compare este perfil com o peso médio de cada característica no histórico.',
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          children: [
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const SizedBox(height: 16),
            for (var i = 0; i < ranking.length; i++) ...[
              _GlobalPesoRow(
                item: ranking[i],
                maxPeso: maxPeso,
              ),
              if (i < ranking.length - 1) const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _GlobalPesoRow extends StatelessWidget {
  const _GlobalPesoRow({
    required this.item,
    required this.maxPeso,
  });

  final CategoriaGlobal item;
  final double maxPeso;

  @override
  Widget build(BuildContext context) {
    final fraction =
        maxPeso > 0 ? (item.pesoPct / maxPeso).clamp(0.05, 1.0) : 0.0;
    final pesoTexto =
        '${item.pesoPct.toStringAsFixed(1).replaceAll('.', ',')}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                item.categoria,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              pesoTexto,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2563EB),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 8,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
          ),
        ),
      ],
    );
  }
}
