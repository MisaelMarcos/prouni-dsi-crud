import 'package:flutter/material.dart';

import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';
import '../repositories/inscricao_repository.dart';
import '../widgets/elegibilidade_badge.dart';
import '../widgets/opcao_curso_dialog.dart';

class InscricaoFormScreen extends StatefulWidget {
  const InscricaoFormScreen({
    super.key,
    required this.repository,
    this.inscricao,
  });

  final InscricaoRepository repository;
  final InscricaoProuni? inscricao;

  @override
  State<InscricaoFormScreen> createState() => _InscricaoFormScreenState();
}

class _InscricaoFormScreenState extends State<InscricaoFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nomeController;
  late final TextEditingController _cpfController;
  late final TextEditingController _notaEnemController;
  late final TextEditingController _rendaController;
  late final TextEditingController _anoController;

  late String _sexo;
  late String _raca;
  late String _uf;
  late List<OpcaoCurso> _opcoesCurso;
  bool _salvando = false;

  bool get _isEdicao => widget.inscricao != null;

  @override
  void initState() {
    super.initState();
    final inicial = widget.inscricao;
    _nomeController = TextEditingController(text: inicial?.nomeCandidato ?? '');
    _cpfController = TextEditingController(text: inicial?.cpf ?? '');
    _notaEnemController = TextEditingController(
      text: inicial != null ? inicial.notaEnem.toString() : '',
    );
    _rendaController = TextEditingController(
      text: inicial != null ? inicial.rendaFamiliar.toStringAsFixed(2) : '',
    );
    _anoController = TextEditingController(
      text: (inicial?.anoConcessao ?? 2019).toString(),
    );

    _sexo = InscricaoProuni.sexosDisponiveis.contains(inicial?.sexo)
        ? inicial!.sexo
        : InscricaoProuni.sexosDisponiveis.first;
    _raca = InscricaoProuni.racasDisponiveis.contains(inicial?.raca)
        ? inicial!.raca
        : InscricaoProuni.racasDisponiveis.first;
    _uf = InscricaoProuni.ufsDisponiveis.contains(inicial?.uf)
        ? inicial!.uf
        : 'PE';

    _opcoesCurso = List<OpcaoCurso>.from(inicial?.opcoesCurso ?? const [])
      ..sort((a, b) => a.ordemOpcao.compareTo(b.ordemOpcao));
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _cpfController.dispose();
    _notaEnemController.dispose();
    _rendaController.dispose();
    _anoController.dispose();
    super.dispose();
  }

  double? _parseNumero(String text) {
    return double.tryParse(text.trim().replaceAll(',', '.'));
  }

  InscricaoProuni _montarInscricaoPreview() {
    final renda = _parseNumero(_rendaController.text) ?? 0.0;
    final nota = _parseNumero(_notaEnemController.text) ?? 0.0;
    final ano = int.tryParse(_anoController.text.trim()) ?? 2019;

    return InscricaoProuni(
      id: widget.inscricao?.id,
      nomeCandidato: _nomeController.text.trim(),
      cpf: _cpfController.text.trim(),
      notaEnem: nota,
      rendaFamiliar: renda,
      sexo: _sexo,
      raca: _raca,
      uf: _uf,
      anoConcessao: ano,
      criadoEm: widget.inscricao?.criadoEm,
      opcoesCurso: _opcoesCurso,
    );
  }

  Future<void> _adicionarOpcao() async {
    final proximaOrdem = _opcoesCurso.isEmpty
        ? 1
        : _opcoesCurso
                .map((o) => o.ordemOpcao)
                .reduce((a, b) => a > b ? a : b) +
            1;
    final nova = await showOpcaoCursoDialog(
      context,
      proximaOrdemSugerida: proximaOrdem,
    );
    if (nova == null) return;
    setState(() {
      _opcoesCurso = [..._opcoesCurso, nova]
        ..sort((a, b) => a.ordemOpcao.compareTo(b.ordemOpcao));
    });
  }

  Future<void> _editarOpcao(int index) async {
    final editada = await showOpcaoCursoDialog(
      context,
      opcaoInicial: _opcoesCurso[index],
    );
    if (editada == null) return;
    setState(() {
      final lista = List<OpcaoCurso>.from(_opcoesCurso);
      lista[index] = editada;
      lista.sort((a, b) => a.ordemOpcao.compareTo(b.ordemOpcao));
      _opcoesCurso = lista;
    });
  }

  void _removerOpcao(int index) {
    setState(() {
      final lista = List<OpcaoCurso>.from(_opcoesCurso);
      lista.removeAt(index);
      _opcoesCurso = lista;
    });
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _salvando = true);
    try {
      final inscricao = _montarInscricaoPreview();
      if (_isEdicao) {
        await widget.repository.atualizarInscricao(inscricao);
      } else {
        await widget.repository.criarInscricao(inscricao);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdicao
                ? 'Inscrição atualizada com sucesso.'
                : 'Inscrição criada com sucesso.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar inscrição: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewRendaValida = _parseNumero(_rendaController.text) != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdicao ? 'Editar Inscrição' : 'Nova Inscrição Prouni'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Dados do Candidato (Entidade Forte)',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _nomeController,
                            decoration: const InputDecoration(
                              labelText: 'Nome do Candidato',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Informe o nome do candidato.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _cpfController,
                                  decoration: const InputDecoration(
                                    labelText: 'CPF',
                                    hintText: '000.000.000-00',
                                  ),
                                  validator: (value) {
                                    final digits = (value ?? '')
                                        .replaceAll(RegExp(r'\D'), '');
                                    if (digits.length != 11) {
                                      return 'Informe um CPF válido com 11 dígitos.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _anoController,
                                  decoration: const InputDecoration(
                                    labelText: 'Ano de Concessão',
                                  ),
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    final ano =
                                        int.tryParse(value?.trim() ?? '');
                                    if (ano == null || ano < 2005 || ano > 2035) {
                                      return 'Ano inválido (2005–2035).';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _notaEnemController,
                                  decoration: const InputDecoration(
                                    labelText: 'Nota ENEM',
                                    hintText: 'Ex.: 685.5',
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  validator: (value) {
                                    final nota = _parseNumero(value ?? '');
                                    if (nota == null || nota < 0 || nota > 1000) {
                                      return 'Informe uma nota entre 0 e 1000.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _rendaController,
                                  decoration: const InputDecoration(
                                    labelText: 'Renda Familiar Per Capita (R\$)',
                                    hintText: 'Ex.: 1450.00',
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  onChanged: (_) => setState(() {}),
                                  validator: (value) {
                                    final renda = _parseNumero(value ?? '');
                                    if (renda == null || renda < 0) {
                                      return 'Informe uma renda válida (>= 0).';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          if (previewRendaValida) ...[
                            const SizedBox(height: 10),
                            ElegibilidadeBadge(
                              inscricao: _montarInscricaoPreview(),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _sexo,
                                  decoration: const InputDecoration(
                                    labelText: 'Sexo',
                                  ),
                                  items: InscricaoProuni.sexosDisponiveis
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(
                                            s == 'F'
                                                ? 'F (Feminino)'
                                                : 'M (Masculino)',
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _sexo = value);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _uf,
                                  decoration: const InputDecoration(
                                    labelText: 'UF',
                                  ),
                                  items: InscricaoProuni.ufsDisponiveis
                                      .map(
                                        (uf) => DropdownMenuItem(
                                          value: uf,
                                          child: Text(uf),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _uf = value);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _raca,
                            decoration: const InputDecoration(
                              labelText: 'Raça / Cor',
                            ),
                            items: InscricaoProuni.racasDisponiveis
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r,
                                    child: Text(r),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _raca = value);
                              }
                            },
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
                                  'Opções de Curso (Entidades Fracas)',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _adicionarOpcao,
                                icon: const Icon(Icons.add),
                                label: const Text('Adicionar Opção'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_opcoesCurso.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                'Nenhuma opção adicionada. Clique em "Adicionar Opção" '
                                'para vincular cursos a esta inscrição.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _opcoesCurso.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final opcao = _opcoesCurso[index];
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    child: Text('${opcao.ordemOpcao}ª'),
                                  ),
                                  title: Text(opcao.nomeCurso),
                                  subtitle: Text(
                                    '${opcao.nomeIes}\n'
                                    '${opcao.turno} • ${opcao.modalidade} • ${opcao.tipoBolsa}',
                                  ),
                                  isThreeLine: true,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Editar opção',
                                        onPressed: () => _editarOpcao(index),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'Remover opção',
                                        onPressed: () => _removerOpcao(index),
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
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _salvando ? null : _salvar,
                      icon: _salvando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        _salvando
                            ? 'Salvando...'
                            : (_isEdicao
                                ? 'Salvar Alterações'
                                : 'Cadastrar Inscrição'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
