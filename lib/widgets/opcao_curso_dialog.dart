import 'package:flutter/material.dart';

import '../models/opcao_curso.dart';

Future<OpcaoCurso?> showOpcaoCursoDialog(
  BuildContext context, {
  OpcaoCurso? opcaoInicial,
  int proximaOrdemSugerida = 1,
}) {
  return showDialog<OpcaoCurso>(
    context: context,
    builder: (context) => _OpcaoCursoDialog(
      opcaoInicial: opcaoInicial,
      proximaOrdemSugerida: proximaOrdemSugerida,
    ),
  );
}

class _OpcaoCursoDialog extends StatefulWidget {
  const _OpcaoCursoDialog({
    this.opcaoInicial,
    required this.proximaOrdemSugerida,
  });

  final OpcaoCurso? opcaoInicial;
  final int proximaOrdemSugerida;

  @override
  State<_OpcaoCursoDialog> createState() => _OpcaoCursoDialogState();
}

class _OpcaoCursoDialogState extends State<_OpcaoCursoDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _ordemController;
  late final TextEditingController _cursoController;
  late final TextEditingController _iesController;

  late String _turno;
  late String _modalidade;
  late String _tipoBolsa;

  @override
  void initState() {
    super.initState();
    final inicial = widget.opcaoInicial;
    _ordemController = TextEditingController(
      text: (inicial?.ordemOpcao ?? widget.proximaOrdemSugerida).toString(),
    );
    _cursoController = TextEditingController(text: inicial?.nomeCurso ?? '');
    _iesController = TextEditingController(text: inicial?.nomeIes ?? '');
    _turno = OpcaoCurso.turnosDisponiveis.contains(inicial?.turno)
        ? inicial!.turno
        : OpcaoCurso.turnosDisponiveis.first;
    _modalidade =
        OpcaoCurso.modalidadesDisponiveis.contains(inicial?.modalidade)
            ? inicial!.modalidade
            : OpcaoCurso.modalidadesDisponiveis.first;
    _tipoBolsa =
        OpcaoCurso.tiposBolsaDisponiveis.contains(inicial?.tipoBolsa)
            ? inicial!.tipoBolsa
            : OpcaoCurso.tiposBolsaDisponiveis.first;
  }

  @override
  void dispose() {
    _ordemController.dispose();
    _cursoController.dispose();
    _iesController.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final ordem = int.parse(_ordemController.text.trim());
    final resultado = OpcaoCurso(
      id: widget.opcaoInicial?.id,
      ordemOpcao: ordem,
      nomeCurso: _cursoController.text.trim(),
      nomeIes: _iesController.text.trim(),
      turno: _turno,
      modalidade: _modalidade,
      tipoBolsa: _tipoBolsa,
    );
    Navigator.of(context).pop(resultado);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.opcaoInicial != null;

    return AlertDialog(
      title: Text(isEdit ? 'Editar Opção de Curso' : 'Nova Opção de Curso'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _ordemController,
                  decoration: const InputDecoration(
                    labelText: 'Ordem da Opção (1, 2, ...)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed < 1) {
                      return 'Informe um número inteiro maior ou igual a 1.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cursoController,
                  decoration: const InputDecoration(
                    labelText: 'Nome do Curso',
                    hintText: 'Ex.: Sistemas de Informação',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o nome do curso.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _iesController,
                  decoration: const InputDecoration(
                    labelText: 'Nome da IES (Instituição)',
                    hintText: 'Ex.: Universidade Católica de Pernambuco',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o nome da IES.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _turno,
                  decoration: const InputDecoration(labelText: 'Turno'),
                  items: OpcaoCurso.turnosDisponiveis
                      .map(
                        (turno) => DropdownMenuItem(
                          value: turno,
                          child: Text(turno),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _turno = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _modalidade,
                  decoration: const InputDecoration(labelText: 'Modalidade'),
                  items: OpcaoCurso.modalidadesDisponiveis
                      .map(
                        (mod) => DropdownMenuItem(
                          value: mod,
                          child: Text(mod),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _modalidade = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _tipoBolsa,
                  decoration: const InputDecoration(labelText: 'Tipo de Bolsa'),
                  items: OpcaoCurso.tiposBolsaDisponiveis
                      .map(
                        (bolsa) => DropdownMenuItem(
                          value: bolsa,
                          child: Text(bolsa),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _tipoBolsa = value);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _confirmar,
          child: Text(isEdit ? 'Salvar Opção' : 'Adicionar'),
        ),
      ],
    );
  }
}
