import 'package:flutter/material.dart';

import '../models/inscricao_prouni.dart';
import '../repositories/inscricao_repository.dart';
import '../widgets/elegibilidade_badge.dart';
import 'inscricao_detail_screen.dart';
import 'inscricao_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    required this.isFirebaseConnected,
  });

  final InscricaoRepository repository;
  final bool isFirebaseConnected;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _termoBusca = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<InscricaoProuni> _filtrar(List<InscricaoProuni> inscricoes) {
    final query = _termoBusca.trim().toLowerCase();
    if (query.isEmpty) {
      return inscricoes;
    }
    return inscricoes.where((item) {
      return item.nomeCandidato.toLowerCase().contains(query) ||
          item.uf.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _abrirFormulario([InscricaoProuni? inscricao]) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => InscricaoFormScreen(
          repository: widget.repository,
          inscricao: inscricao,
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
          inscricaoId: id,
          initialData: inscricao,
        ),
      ),
    );
  }

  Future<void> _confirmarExclusao(InscricaoProuni inscricao) async {
    final id = inscricao.id;
    if (id == null) return;

    final totalOpcoes = inscricao.opcoesCurso.length;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Exclusão em Cascata'),
        content: Text(
          'Deseja excluir permanentemente a inscrição de '
          '"${inscricao.nomeCandidato}"?\n\n'
          'Atenção: esta operação realiza exclusão em cascata e também '
          'removerá todas as $totalOpcoes opção(ões) de curso vinculadas '
          '(entidades fracas em opcoes_curso).',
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
            child: const Text('Excluir Tudo'),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prouni — Gestão de Inscrições (DSI)'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _StatusConexaoBadge(
              isFirebaseConnected: widget.isFirebaseConnected,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'Buscar por nome do candidato ou UF',
                    hintText: 'Ex.: Maria, PE, SP...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _termoBusca.isNotEmpty
                        ? IconButton(
                            tooltip: 'Limpar busca',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _termoBusca = '');
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                  ),
                  onChanged: (value) => setState(() => _termoBusca = value),
                ),
              ),
              Expanded(
                child: StreamBuilder<List<InscricaoProuni>>(
                  stream: widget.repository.listarInscricoes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Erro ao carregar inscrições: ${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final filtradas = _filtrar(snapshot.data!);
                    if (filtradas.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.school_outlined,
                                size: 56,
                                color: Theme.of(context).colorScheme.outline,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _termoBusca.isEmpty
                                    ? 'Nenhuma inscrição cadastrada ainda.'
                                    : 'Nenhuma inscrição encontrada para "$_termoBusca".',
                                style: Theme.of(context).textTheme.titleMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: filtradas.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = filtradas[index];
                        return _InscricaoCard(
                          inscricao: item,
                          onVisualizar: () => _abrirDetalhes(item),
                          onEditar: () => _abrirFormulario(item),
                          onExcluir: () => _confirmarExclusao(item),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nova Inscrição'),
      ),
    );
  }
}

class _StatusConexaoBadge extends StatelessWidget {
  const _StatusConexaoBadge({required this.isFirebaseConnected});

  final bool isFirebaseConnected;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isFirebaseConnected ? Colors.green.shade100 : Colors.amber.shade100;
    final fgColor =
        isFirebaseConnected ? Colors.green.shade900 : Colors.amber.shade900;
    final icon =
        isFirebaseConnected ? Icons.cloud_done : Icons.warning_amber_rounded;
    final label = isFirebaseConnected
        ? 'Firebase Firestore'
        : 'Modo Local — Configure .env';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fgColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fgColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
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

  @override
  Widget build(BuildContext context) {
    final opcoes = inscricao.opcoesCurso;
    final theme = Theme.of(context);

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onVisualizar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inscricao.nomeCandidato,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'CPF: ${inscricao.cpf}  •  UF: ${inscricao.uf}  •  '
                          'Ano: ${inscricao.anoConcessao}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: 'Visualizar',
                        onPressed: onVisualizar,
                        icon: const Icon(Icons.visibility_outlined),
                      ),
                      IconButton(
                        tooltip: 'Editar',
                        onPressed: onEditar,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Excluir',
                        onPressed: onExcluir,
                        icon: Icon(
                          Icons.delete_outline,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Nota ENEM: ${inscricao.notaEnem.toStringAsFixed(1)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Renda: ${formatarMoedaBr(inscricao.rendaFamiliar)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  ElegibilidadeBadge(inscricao: inscricao),
                ],
              ),
              const Divider(height: 24),
              Text(
                '${opcoes.length} opção(ões) de curso:',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              if (opcoes.isEmpty)
                Text(
                  'Nenhuma opção de curso vinculada.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: opcoes.map((opcao) {
                    return Chip(
                      avatar: CircleAvatar(
                        child: Text(
                          '${opcao.ordemOpcao}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      label: Text(
                        '${opcao.nomeCurso} (${opcao.modalidade} • ${opcao.tipoBolsa})',
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
