import 'package:flutter/material.dart';

import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';
import '../repositories/inscricao_repository.dart';
import '../repositories/storage_repository.dart';
import '../widgets/elegibilidade_badge.dart';
import '../widgets/opcao_curso_dialog.dart';
import 'inscricao_form_screen.dart';

class InscricaoDetailScreen extends StatefulWidget {
  const InscricaoDetailScreen({
    super.key,
    required this.repository,
    required this.storageRepository,
    required this.inscricaoId,
    this.initialData,
  });

  final InscricaoRepository repository;
  final StorageRepository storageRepository;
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
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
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
          storageRepository: widget.storageRepository,
          inscricao: inscricao,
        ),
      ),
    );
  }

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
            title: Text(
              inscricao?.nomeCandidato ?? 'Detalhes da Inscrição',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              if (inscricao != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.tonalIcon(
                    onPressed: () => _editarInscricao(inscricao!),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar'),
                  ),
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
      return const Center(
        child: Text(
          'Não foi possível carregar os dados da inscrição no momento. Tente novamente.',
        ),
      );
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

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.person_outline,
                        title: 'Dados do Candidato',
                      ),
                      const SizedBox(height: 18),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 560;
                          final temFoto = inscricao.fotoUrl != null &&
                              inscricao.fotoUrl!.trim().isNotEmpty;
                          final candidateTitle = Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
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
                                          fontSize: 16,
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
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'CPF ${inscricao.cpf} • ${inscricao.uf}',
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 13.5,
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
                                candidateTitle,
                                const SizedBox(height: 12),
                                ElegibilidadeBadge(inscricao: inscricao),
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(child: candidateTitle),
                              const SizedBox(width: 12),
                              ElegibilidadeBadge(inscricao: inscricao),
                            ],
                          );
                        },
                      ),
                      const Divider(height: 28, color: Color(0xFFE2E8F0)),
                      Wrap(
                        spacing: 14,
                        runSpacing: 14,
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
                          _CampoDetalhe(
                            label: 'Raça/Cor',
                            valor: inscricao.raca,
                          ),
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
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 520;
                          final header = _SectionHeader(
                            icon: Icons.menu_book_outlined,
                            title: 'Opções de Curso (${opcoes.length})',
                          );
                          final addButton = FilledButton.icon(
                            onPressed: () => _adicionarOpcao(inscricao),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Adicionar Opção'),
                          );

                          if (compact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                header,
                                const SizedBox(height: 12),
                                addButton,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: header),
                              const SizedBox(width: 12),
                              addButton,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      if (opcoes.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Text(
                            'Nenhuma opção de curso cadastrada para esta inscrição.',
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0; i < opcoes.length; i++) ...[
                              _OpcaoCursoDetailCard(
                                opcao: opcoes[i],
                                onEditar: () => _editarOpcao(opcoes[i]),
                                onRemover: () => _removerOpcao(opcoes[i]),
                              ),
                              if (i < opcoes.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF0B3D91).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: const Color(0xFF0B3D91)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
          ),
        ),
      ],
    );
  }
}

class _OpcaoCursoDetailCard extends StatelessWidget {
  const _OpcaoCursoDetailCard({
    required this.opcao,
    required this.onEditar,
    required this.onRemover,
  });

  final OpcaoCurso opcao;
  final VoidCallback onEditar;
  final VoidCallback onRemover;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFE0EAFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${opcao.ordemOpcao}ª',
              style: const TextStyle(
                color: Color(0xFF0B3D91),
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  opcao.nomeCurso,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  opcao.nomeIes,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _TagChip(label: opcao.turno),
                    _TagChip(label: opcao.modalidade),
                    _TagChip(
                      label: opcao.tipoBolsa,
                      highlighted: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              IconButton(
                tooltip: 'Editar opção',
                onPressed: onEditar,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Remover opção',
                onPressed: onRemover,
                icon: Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted
            ? const Color(0xFF0B3D91).withValues(alpha: 0.08)
            : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted
              ? const Color(0xFF0B3D91).withValues(alpha: 0.25)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: highlighted
              ? const Color(0xFF0B3D91)
              : const Color(0xFF475569),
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
    return Container(
      width: 192,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}
