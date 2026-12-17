import 'package:flutter/material.dart';

import '../models/banner_item.dart';
import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';
import '../models/usuario_perfil.dart';
import '../repositories/auth_repository.dart';
import '../repositories/inscricao_repository.dart';
import '../repositories/storage_repository.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/elegibilidade_badge.dart';
import 'inscricao_detail_screen.dart';
import 'inscricao_form_screen.dart';
import 'mapa_inscricoes_screen.dart';
import 'perfil_screen.dart';
import 'simulador_bolsa_screen.dart';

enum _FiltroElegibilidade {
  todas('Todas'),
  integral('Bolsa Integral'),
  parcial('Bolsa Parcial'),
  acimaLimite('Acima do limite');

  const _FiltroElegibilidade(this.label);
  final String label;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    required this.authRepository,
    required this.storageRepository,
    required this.usuario,
    required this.isFirebaseConnected,
  });

  final InscricaoRepository repository;
  final AuthRepository authRepository;
  final StorageRepository storageRepository;
  final UsuarioPerfil usuario;
  final bool isFirebaseConnected;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _termoBusca = '';
  _FiltroElegibilidade _filtroElegibilidade = _FiltroElegibilidade.todas;
  List<BannerItem> _banners = const [];
  bool _carregandoBanners = true;

  @override
  void initState() {
    super.initState();
    _carregarBanners();
  }

  Future<void> _carregarBanners() async {
    final banners = await widget.storageRepository.listarBanners();
    if (!mounted) return;
    setState(() {
      _banners = banners;
      _carregandoBanners = false;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<InscricaoProuni> _filtrar(List<InscricaoProuni> inscricoes) {
    final query = _termoBusca.trim().toLowerCase();
    final queryDigits = query.replaceAll(RegExp(r'\D'), '');

    return inscricoes.where((item) {
      final matchesFilter = switch (_filtroElegibilidade) {
        _FiltroElegibilidade.todas => true,
        _FiltroElegibilidade.integral =>
          item.elegibilidadeBolsa.contains('Integral'),
        _FiltroElegibilidade.parcial =>
          item.elegibilidadeBolsa.contains('Parcial'),
        _FiltroElegibilidade.acimaLimite =>
          item.elegibilidadeBolsa.toLowerCase().contains('acima'),
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;

      final cpfDigits = item.cpf.replaceAll(RegExp(r'\D'), '');
      final matchesCpf = item.cpf.toLowerCase().contains(query) ||
          (queryDigits.isNotEmpty && cpfDigits.contains(queryDigits));
      final matchesCurso = item.opcoesCurso.any(
        (op) =>
            op.nomeCurso.toLowerCase().contains(query) ||
            op.nomeIes.toLowerCase().contains(query),
      );

      return item.nomeCandidato.toLowerCase().contains(query) ||
          item.uf.toLowerCase().contains(query) ||
          matchesCpf ||
          matchesCurso;
    }).toList();
  }

  void _limparFiltros() {
    _searchController.clear();
    setState(() {
      _termoBusca = '';
      _filtroElegibilidade = _FiltroElegibilidade.todas;
    });
  }

  Future<void> _abrirFormulario([InscricaoProuni? inscricao]) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => InscricaoFormScreen(
          repository: widget.repository,
          storageRepository: widget.storageRepository,
          inscricao: inscricao,
        ),
      ),
    );
  }

  Future<void> _abrirSimulador() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const SimuladorBolsaScreen(),
      ),
    );
  }

  Future<void> _abrirMapa() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MapaInscricoesScreen(
          repository: widget.repository,
          storageRepository: widget.storageRepository,
        ),
      ),
    );
  }

  Future<void> _abrirPerfil() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PerfilScreen(
          authRepository: widget.authRepository,
          storageRepository: widget.storageRepository,
          usuario: widget.usuario,
        ),
      ),
    );
  }

  Future<void> _abrirDetalhes(InscricaoProuni inscricao) async {
    final id = inscricao.id;
    if (id == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => InscricaoDetailScreen(
          repository: widget.repository,
          storageRepository: widget.storageRepository,
          inscricaoId: id,
          initialData: inscricao,
        ),
      ),
    );
  }

  Future<bool> _pedirConfirmacaoExclusao(InscricaoProuni inscricao) async {
    final totalOpcoes = inscricao.opcoesCurso.length;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Inscrição'),
        content: Text(
          'Deseja excluir a inscrição de "${inscricao.nomeCandidato}"? '
          'Todas as $totalOpcoes opção(ões) de curso vinculadas a este '
          'candidato também serão removidas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    return confirmado == true;
  }

  Future<void> _executarExclusao(InscricaoProuni inscricao) async {
    final id = inscricao.id;
    if (id == null) return;

    try {
      await widget.repository.deletarInscricao(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Inscrição de ${inscricao.nomeCandidato} e suas opções foram excluídas.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao excluir inscrição: $e')),
      );
    }
  }

  Future<void> _confirmarExclusao(InscricaoProuni inscricao) async {
    final confirmado = await _pedirConfirmacaoExclusao(inscricao);
    if (!confirmado || !mounted) return;
    await _executarExclusao(inscricao);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<InscricaoProuni>>(
          stream: widget.repository.listarInscricoes(),
          builder: (context, snapshot) {
            final todas = snapshot.data ?? const <InscricaoProuni>[];
            final filtradas = _filtrar(todas);

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HeroHeaderCard(
                        primeiroNome: widget.usuario.primeiroNome,
                        onAbrirPerfil: _abrirPerfil,
                        onNovaInscricao: () => _abrirFormulario(),
                        onAbrirSimulador: _abrirSimulador,
                        onAbrirMapa: _abrirMapa,
                      ),
                      if (_carregandoBanners || _banners.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        BannerCarousel(
                          banners: _banners,
                          carregando: _carregandoBanners,
                          onAbrirSimulador: _abrirSimulador,
                          onAbrirMapa: _abrirMapa,
                        ),
                      ],
                      const SizedBox(height: 20),
                      _KpiSummaryGrid(inscricoes: todas),
                      const SizedBox(height: 20),
                      _SearchAndFilterBar(
                        controller: _searchController,
                        termoBusca: _termoBusca,
                        filtroSelecionado: _filtroElegibilidade,
                        totalResultados: filtradas.length,
                        totalGeral: todas.length,
                        onSearchChanged: (value) =>
                            setState(() => _termoBusca = value),
                        onClearSearch: () {
                          _searchController.clear();
                          setState(() => _termoBusca = '');
                        },
                        onFilterChanged: (filtro) =>
                            setState(() => _filtroElegibilidade = filtro),
                      ),
                      const SizedBox(height: 20),
                      if (snapshot.hasError)
                        _ErrorStateCard(error: snapshot.error.toString())
                      else if (!snapshot.hasData)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 64),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (filtradas.isEmpty)
                        _EmptyStateCard(
                          hasAnyRecords: todas.isNotEmpty,
                          termoBusca: _termoBusca,
                          onCadastrar: () => _abrirFormulario(),
                          onLimparFiltros: _limparFiltros,
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0; i < filtradas.length; i++) ...[
                              Dismissible(
                                key: ValueKey(filtradas[i].id ?? 'item-$i'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade600,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Excluir',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                confirmDismiss: (_) =>
                                    _pedirConfirmacaoExclusao(filtradas[i]),
                                onDismissed: (_) =>
                                    _executarExclusao(filtradas[i]),
                                child: _InscricaoCard(
                                  inscricao: filtradas[i],
                                  onVisualizar: () =>
                                      _abrirDetalhes(filtradas[i]),
                                  onEditar: () =>
                                      _abrirFormulario(filtradas[i]),
                                  onExcluir: () =>
                                      _confirmarExclusao(filtradas[i]),
                                ),
                              ),
                              if (i < filtradas.length - 1)
                                const SizedBox(height: 16),
                            ],
                          ],
                        ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeroHeaderCard extends StatelessWidget {
  const _HeroHeaderCard({
    required this.primeiroNome,
    required this.onAbrirPerfil,
    required this.onNovaInscricao,
    required this.onAbrirSimulador,
    required this.onAbrirMapa,
  });

  final String primeiroNome;
  final VoidCallback onAbrirPerfil;
  final VoidCallback onNovaInscricao;
  final VoidCallback onAbrirSimulador;
  final VoidCallback onAbrirMapa;

  @override
  Widget build(BuildContext context) {
    final isMobilePadding = MediaQuery.sizeOf(context).width < 600;
    return Container(
      padding: EdgeInsets.all(isMobilePadding ? 16 : 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B3D91), Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(isMobilePadding ? 16 : 20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B3D91).withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;
          final isCompact = constraints.maxWidth < 720;

          if (isMobile) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Portal Prouni',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: onAbrirPerfil,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      icon: const Icon(Icons.account_circle_outlined, size: 16),
                      label: Text(primeiroNome),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onAbrirMapa,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        icon: const Icon(Icons.map_outlined, size: 16),
                        label: const Text(
                          'Mapa',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onAbrirSimulador,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        icon: const Icon(Icons.auto_graph_rounded, size: 16),
                        label: const Text(
                          'Simulador',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onNovaInscricao,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0B3D91),
                          elevation: 1,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text(
                          'Nova',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          final titleBlock = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Prouni — Gestão de Inscrições',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Gerencie inscrições de candidatos, elegibilidade de bolsa e opções de curso.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final perfilPillButton = OutlinedButton.icon(
            onPressed: onAbrirPerfil,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.45),
                width: 1.2,
              ),
              backgroundColor: Colors.white.withValues(alpha: 0.14),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            icon: const Icon(Icons.account_circle_outlined, size: 20),
            label: Text('Olá, $primeiroNome'),
          );

          final mapaButton = OutlinedButton.icon(
            onPressed: onAbrirMapa,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.72),
                width: 1.4,
              ),
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            icon: const Icon(Icons.map_outlined, size: 20),
            label: const Text('Mapa'),
          );

          final simuladorButton = OutlinedButton.icon(
            onPressed: onAbrirSimulador,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(
                color: Colors.white.withValues(alpha: 0.72),
                width: 1.4,
              ),
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            icon: const Icon(Icons.auto_graph_rounded, size: 20),
            label: const Text('Simulador de Bolsa'),
          );

          final actionButton = ElevatedButton.icon(
            onPressed: onNovaInscricao,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0B3D91),
              elevation: 2,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Nova Inscrição'),
          );

          final actionsWrap = Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: isCompact ? WrapAlignment.start : WrapAlignment.end,
            children: [
              perfilPillButton,
              mapaButton,
              simuladorButton,
              actionButton,
            ],
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleBlock,
                const SizedBox(height: 18),
                actionsWrap,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 20),
              actionsWrap,
            ],
          );
        },
      ),
    );
  }
}

class _KpiSummaryGrid extends StatelessWidget {
  const _KpiSummaryGrid({required this.inscricoes});

  final List<InscricaoProuni> inscricoes;

  @override
  Widget build(BuildContext context) {
    final totalInscricoes = inscricoes.length;
    final totalOpcoes = inscricoes.fold<int>(
      0,
      (sum, item) => sum + item.opcoesCurso.length,
    );
    final elegiveisIntegral = inscricoes
        .where((i) => i.elegibilidadeBolsa.contains('Integral'))
        .length;
    final mediaEnem = inscricoes.isEmpty
        ? 0.0
        : inscricoes.fold<double>(0, (sum, i) => sum + i.notaEnem) /
            inscricoes.length;

    final cards = [
      _KpiData(
        label: 'Total de Inscrições',
        value: '$totalInscricoes',
        icon: Icons.people_alt_rounded,
        accentColor: const Color(0xFF1565C0),
      ),
      _KpiData(
        label: 'Opções de Curso',
        value: '$totalOpcoes',
        icon: Icons.menu_book_rounded,
        accentColor: const Color(0xFF0D9488),
      ),
      _KpiData(
        label: 'Elegíveis Bolsa 100%',
        value: '$elegiveisIntegral',
        icon: Icons.verified_rounded,
        accentColor: const Color(0xFF16A34A),
      ),
      _KpiData(
        label: 'Média Nota Enem',
        value: mediaEnem.toStringAsFixed(1),
        icon: Icons.analytics_rounded,
        accentColor: const Color(0xFF4F46E5),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 880) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                Expanded(child: _KpiCard(data: cards[i])),
                if (i < cards.length - 1) const SizedBox(width: 14),
              ],
            ],
          );
        }

        const columns = 2;
        const spacing = 10.0;
        final itemWidth = (width - spacing * (columns - 1)) / columns;
        final compactCard = width < 560;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final data in cards)
              SizedBox(
                width: itemWidth,
                child: _KpiCard(data: data, compact: compactCard),
              ),
          ],
        );
      },
    );
  }
}

class _KpiData {
  const _KpiData({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data, this.compact = false});

  final _KpiData data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 18),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(compact ? 8 : 11),
              decoration: BoxDecoration(
                color: data.accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                data.icon,
                color: data.accentColor,
                size: compact ? 18 : 22,
              ),
            ),
            SizedBox(width: compact ? 10 : 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.value,
                    style: TextStyle(
                      fontSize: compact ? 18 : 22,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 11.5 : 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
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

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({
    required this.controller,
    required this.termoBusca,
    required this.filtroSelecionado,
    required this.totalResultados,
    required this.totalGeral,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onFilterChanged,
  });

  final TextEditingController controller;
  final String termoBusca;
  final _FiltroElegibilidade filtroSelecionado;
  final int totalResultados;
  final int totalGeral;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<_FiltroElegibilidade> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Buscar por candidato, CPF, UF ou curso...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF64748B),
                ),
                suffixIcon: termoBusca.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpar busca',
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.clear_rounded),
                      )
                    : null,
              ),
              onChanged: onSearchChanged,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _FiltroElegibilidade.values.map((filtro) {
                      final selected = filtro == filtroSelecionado;
                      return ChoiceChip(
                        label: Text(filtro.label),
                        selected: selected,
                        onSelected: (_) => onFilterChanged(filtro),
                        selectedColor:
                            const Color(0xFF0B3D91).withValues(alpha: 0.12),
                        backgroundColor: const Color(0xFFF8FAFC),
                        labelStyle: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? const Color(0xFF0B3D91)
                              : const Color(0xFF475569),
                          fontSize: 13,
                        ),
                        side: BorderSide(
                          color: selected
                              ? const Color(0xFF0B3D91).withValues(alpha: 0.4)
                              : const Color(0xFFE2E8F0),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                ),
                if (totalGeral > 0) ...[
                  const SizedBox(width: 12),
                  Text(
                    '$totalResultados de $totalGeral',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InscricaoCard extends StatelessWidget {
  const _InscricaoCard({
    required this.inscricao,
    required this.onVisualizar,
    required this.onEditar,
    required this.onExcluir,
  });

  final InscricaoProuni inscricao;
  final VoidCallback onVisualizar;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  String _iniciais(String nome) {
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) {
      return partes.first.substring(0, 1).toUpperCase();
    }
    return '${partes.first.substring(0, 1)}${partes.last.substring(0, 1)}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final opcoes = inscricao.opcoesCurso;
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onVisualizar,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 600;
                  final temFoto = inscricao.fotoUrl != null &&
                      inscricao.fotoUrl!.trim().isNotEmpty;
                  final headerInfo = Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: const Color(0xFFE0EAFF),
                        foregroundColor: const Color(0xFF0B3D91),
                        backgroundImage: temFoto
                            ? NetworkImage(inscricao.fotoUrl!)
                            : null,
                        onBackgroundImageError:
                            temFoto ? (_, __) {} : null,
                        child: temFoto
                            ? null
                            : Text(
                                _iniciais(inscricao.nomeCandidato),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              inscricao.nomeCandidato,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${inscricao.cpf}  •  ${inscricao.uf}  •  '
                              'Ano ${inscricao.anoConcessao}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF64748B),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        headerInfo,
                        const SizedBox(height: 12),
                        ElegibilidadeBadge(inscricao: inscricao),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: headerInfo),
                      const SizedBox(width: 12),
                      ElegibilidadeBadge(inscricao: inscricao),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MetricPill(
                    icon: Icons.school_outlined,
                    label: 'Nota Enem',
                    value: inscricao.notaEnem.toStringAsFixed(1),
                    tintColor: const Color(0xFF4F46E5),
                  ),
                  _MetricPill(
                    icon: Icons.payments_outlined,
                    label: 'Renda Familiar',
                    value: formatarMoedaBr(inscricao.rendaFamiliar),
                    tintColor: const Color(0xFF0D9488),
                  ),
                  _MetricPill(
                    icon: Icons.badge_outlined,
                    label: 'Sexo / Raça',
                    value: '${inscricao.sexo} • ${inscricao.raca}',
                    tintColor: const Color(0xFF475569),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 16,
                          color: Color(0xFF0B3D91),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Opções de Curso (${opcoes.length})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (opcoes.isEmpty)
                      const Text(
                        'Nenhuma opção de curso vinculada.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF94A3B8),
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (var i = 0; i < opcoes.length; i++) ...[
                            _OpcaoCursoRow(opcao: opcoes[i]),
                            if (i < opcoes.length - 1)
                              const SizedBox(height: 8),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: onVisualizar,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('Detalhes'),
                  ),
                  TextButton.icon(
                    onPressed: onEditar,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: onExcluir,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Excluir'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.tintColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tintColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tintColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tintColor.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tintColor),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OpcaoCursoRow extends StatelessWidget {
  const _OpcaoCursoRow({required this.opcao});

  final OpcaoCurso opcao;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF0B3D91).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${opcao.ordemOpcao}ª',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0B3D91),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${opcao.nomeCurso} — ${opcao.nomeIes} · '
              '${opcao.turno} · ${opcao.tipoBolsa}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.hasAnyRecords,
    required this.termoBusca,
    required this.onCadastrar,
    required this.onLimparFiltros,
  });

  final bool hasAnyRecords;
  final String termoBusca;
  final VoidCallback onCadastrar;
  final VoidCallback onLimparFiltros;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0B3D91).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasAnyRecords ? Icons.search_off_rounded : Icons.school_rounded,
                size: 40,
                color: const Color(0xFF0B3D91),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasAnyRecords
                  ? termoBusca.trim().isNotEmpty
                      ? 'Nenhuma inscrição encontrada para "$termoBusca".'
                      : 'Nenhuma inscrição corresponde ao filtro selecionado.'
                  : 'Nenhuma inscrição cadastrada ainda.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyRecords
                  ? 'Tente ajustar o termo de busca ou limpar os filtros aplicados.'
                  : 'Comece cadastrando um candidato e suas opções de curso do Prouni.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            if (hasAnyRecords)
              FilledButton.tonalIcon(
                onPressed: onLimparFiltros,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Limpar filtros'),
              )
            else
              FilledButton.icon(
                onPressed: onCadastrar,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Cadastrar primeira inscrição'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  const _ErrorStateCard({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade700, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Não foi possível carregar as inscrições no momento. Tente novamente.',
                style: TextStyle(color: Colors.red.shade900),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
