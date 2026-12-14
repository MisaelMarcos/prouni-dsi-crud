import 'package:flutter/material.dart';

import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';
import '../repositories/inscricao_repository.dart';
import '../widgets/elegibilidade_badge.dart';
import '../widgets/opcao_curso_dialog.dart';
import 'inscricao_form_screen.dart';

class InscricaoDetailScreen extends StatefulWidget {
  const InscricaoDetailScreen({
    super.key,
    required this.repository,
    required this.inscricaoId,
    this.initialData,
  });

  final InscricaoRepository repository;
  final String inscricaoId;
  final InscricaoProuni? initialData;

  @override
  State<InscricaoDetailScreen> createState() => _InscricaoDetailScreenState();
}

class _InscricaoDetailScreenState extends State<InscricaoDetailScreen> {
  Future<void> _adicionarOpcao(InscricaoProuni inscricao) async {
    final opcoes = inscricao.opcoesCurso;
    final proximaOrdem = opcoes.isEmpty
        ? 1
        : opcoes.map((o) => o.ordemOpcao).reduce((a, b) => a > b ? a : b) + 1;

    final nova = await showOpcaoCursoDialog(
      context,
      proximaOrdemSugerida: proximaOrdem,
    );
    if (nova == null || !mounted) return;

    try {
      await widget.repository.adicionarOpcaoCurso(widget.inscricaoId, nova);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opção de curso adicionada.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao adicionar opção: $e')),
      );
    }
  }

  Future<void> _editarOpcao(OpcaoCurso opcao) async {
    final editada = await showOpcaoCursoDialog(
      context,
      opcaoInicial: opcao,
    );
    if (editada == null || !mounted) return;

    try {
      await widget.repository.atualizarOpcaoCurso(widget.inscricaoId, editada);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opção de curso atualizada.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao atualizar opção: $e')),
      );
    }
  }

  Future<void> _removerOpcao(OpcaoCurso opcao) async {
    final opcaoId = opcao.id;
    if (opcaoId == null) return;

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover Opção de Curso'),
        content: Text(
          'Remover a opção "${opcao.nomeCurso}" (${opcao.nomeIes}) desta inscrição?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

    try {
      await widget.repository.removerOpcaoCurso(widget.inscricaoId, opcaoId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opção de curso removida.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao remover opção: $e')),
      );
    }
  }

  Future<void> _editarInscricao(InscricaoProuni inscricao) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => InscricaoFormScreen(
          repository: widget.repository,
          inscricao: inscricao,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<InscricaoProuni>>(
      stream: widget.repository.listarInscricoes(),
      builder: (context, snapshot) {
        InscricaoProuni? inscricao;
        if (snapshot.hasData) {
          for (final item in snapshot.data!) {
            if (item.id == widget.inscricaoId) {
              inscricao = item;
              break;
            }
          }
        } else {
          inscricao = widget.initialData;
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(inscricao?.nomeCandidato ?? 'Detalhes da Inscrição'),
            actions: [
              if (inscricao != null)
                IconButton(
                  tooltip: 'Editar inscrição',
                  onPressed: () => _editarInscricao(inscricao!),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: _buildBody(context, snapshot, inscricao),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<List<InscricaoProuni>> snapshot,
    InscricaoProuni? inscricao,
  ) {
    if (snapshot.hasError) {
      return Center(child: Text('Erro ao carregar dados: ${snapshot.error}'));
    }
    if (!snapshot.hasData && inscricao == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (inscricao == null) {
      return const Center(
        child: Text('Inscrição não encontrada ou foi removida.'),
      );
    }

    final opcoes = inscricao.opcoesCurso;
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            inscricao.nomeCandidato,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ElegibilidadeBadge(inscricao: inscricao),
                      ],
                    ),
                    const Divider(height: 24),
                    Wrap(
                      spacing: 24,
                      runSpacing: 12,
                      children: [
                        _CampoDetalhe(label: 'CPF', valor: inscricao.cpf),
                        _CampoDetalhe(
                          label: 'Nota ENEM',
                          valor: inscricao.notaEnem.toStringAsFixed(1),
                        ),
                        _CampoDetalhe(
                          label: 'Renda Familiar',
                          valor: formatarMoedaBr(inscricao.rendaFamiliar),
                        ),
                        _CampoDetalhe(label: 'Sexo', valor: inscricao.sexo),
                        _CampoDetalhe(label: 'Raça/Cor', valor: inscricao.raca),
                        _CampoDetalhe(label: 'UF', valor: inscricao.uf),
                        _CampoDetalhe(
                          label: 'Ano de Concessão',
                          valor: inscricao.anoConcessao.toString(),
                        ),
                        _CampoDetalhe(
                          label: 'Criado em',
                          valor: formatarDataBr(inscricao.criadoEm),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Opções de Curso (${opcoes.length})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => _adicionarOpcao(inscricao),
                          icon: const Icon(Icons.add),
                          label: const Text('Adicionar Opção'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (opcoes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Nenhuma opção de curso cadastrada para esta inscrição.',
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: opcoes.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final opcao = opcoes[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              child: Text('${opcao.ordemOpcao}ª'),
                            ),
                            title: Text(
                              opcao.nomeCurso,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${opcao.nomeIes}\n'
                              'Turno: ${opcao.turno} • '
                              'Modalidade: ${opcao.modalidade} • '
                              '${opcao.tipoBolsa}',
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Editar opção',
                                  onPressed: () => _editarOpcao(opcao),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip: 'Remover opção',
                                  onPressed: () => _removerOpcao(opcao),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampoDetalhe extends StatelessWidget {
  const _CampoDetalhe({required this.label, required this.valor});

  final String label;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
