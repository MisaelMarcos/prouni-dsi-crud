import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';
import '../repositories/inscricao_repository.dart';
import '../repositories/storage_repository.dart';
import '../widgets/elegibilidade_badge.dart';
import '../widgets/opcao_curso_dialog.dart';

class InscricaoFormScreen extends StatefulWidget {
  const InscricaoFormScreen({
    super.key,
    required this.repository,
    required this.storageRepository,
    this.inscricao,
  });

  final InscricaoRepository repository;
  final StorageRepository storageRepository;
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
  String? _fotoUrl;
  bool _enviandoFoto = false;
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
    _fotoUrl = inicial?.fotoUrl;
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
      fotoUrl: _fotoUrl,
      criadoEm: widget.inscricao?.criadoEm,
      opcoesCurso: _opcoesCurso,
    );
  }

  Future<ImageSource?> _selecionarOrigemFoto() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Escolher foto do candidato',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Tirar foto com a câmera'),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Escolher da galeria'),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _escolherFoto() async {
    final origem = await _selecionarOrigemFoto();
    if (origem == null || !mounted) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: origem,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      setState(() => _enviandoFoto = true);

      final url = await widget.storageRepository.uploadImagem(
        bytes: bytes,
        caminhoArquivo:
            'candidatos/${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: picked.mimeType ?? 'image/jpeg',
      );

      if (!mounted) return;
      setState(() => _fotoUrl = url);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto do candidato atualizada!')),
      );
    } on StorageException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível enviar a foto. Tente novamente.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _enviandoFoto = false);
      }
    }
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
        title: Text(
          _isEdicao ? 'Editar Inscrição' : 'Nova Inscrição Prouni',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FormSectionHeader(
                            icon: Icons.person_outline,
                            title: 'Dados do Candidato',
                            subtitle:
                                'Informações socioeconômicas e nota do ENEM para cálculo de elegibilidade.',
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: const Color(0xFFE0EAFF),
                                foregroundColor: const Color(0xFF0B3D91),
                                backgroundImage: (_fotoUrl != null &&
                                        _fotoUrl!.trim().isNotEmpty)
                                    ? NetworkImage(_fotoUrl!)
                                    : null,
                                onBackgroundImageError: (_fotoUrl != null &&
                                        _fotoUrl!.trim().isNotEmpty)
                                    ? (_, __) {}
                                    : null,
                                child: (_fotoUrl != null &&
                                        _fotoUrl!.trim().isNotEmpty)
                                    ? null
                                    : const Icon(
                                        Icons.person_outline_rounded,
                                        size: 28,
                                      ),
                              ),
                              const SizedBox(width: 14),
                              OutlinedButton.icon(
                                onPressed: (_salvando || _enviandoFoto)
                                    ? null
                                    : _escolherFoto,
                                icon: _enviandoFoto
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 18,
                                      ),
                                label: Text(
                                  _enviandoFoto
                                      ? 'Enviando...'
                                      : 'Escolher Foto',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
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
                          const SizedBox(height: 14),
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
                              const SizedBox(width: 14),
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
                                    if (ano == null ||
                                        ano < 2005 ||
                                        ano > 2035) {
                                      return 'Ano inválido (2005–2035).';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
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
                                    if (nota == null ||
                                        nota < 0 ||
                                        nota > 1000) {
                                      return 'Informe uma nota entre 0 e 1000.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: TextFormField(
                                  controller: _rendaController,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Renda Familiar Per Capita (R\$)',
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
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                    'Prévia de Elegibilidade:',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                  ElegibilidadeBadge(
                                    inscricao: _montarInscricaoPreview(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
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
                              const SizedBox(width: 14),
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
                          const SizedBox(height: 14),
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
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final compact = constraints.maxWidth < 560;
                              final header = _FormSectionHeader(
                                icon: Icons.menu_book_outlined,
                                title:
                                    'Opções de Curso Escolhidas (${_opcoesCurso.length})',
                                subtitle:
                                    'Cursos e instituições escolhidos pelo candidato.',
                              );
                              final button = FilledButton.tonalIcon(
                                onPressed: _adicionarOpcao,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Adicionar Opção'),
                              );

                              if (compact) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    header,
                                    const SizedBox(height: 12),
                                    button,
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: header),
                                  const SizedBox(width: 12),
                                  button,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          if (_opcoesCurso.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: const Text(
                                'Nenhuma opção de curso adicionada ainda. '
                                'Clique em "Adicionar Opção" para incluir cursos nesta inscrição.',
                                style: TextStyle(color: Color(0xFF64748B)),
                              ),
                            )
                          else
                            Column(
                              children: [
                                for (var index = 0;
                                    index < _opcoesCurso.length;
                                    index++) ...[
                                  _OpcaoCursoFormCard(
                                    opcao: _opcoesCurso[index],
                                    onEditar: () => _editarOpcao(index),
                                    onRemover: () => _removerOpcao(index),
                                  ),
                                  if (index < _opcoesCurso.length - 1)
                                    const SizedBox(height: 12),
                                ],
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      onPressed:
                          (_salvando || _enviandoFoto) ? null : _salvar,
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: _salvando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        _salvando
                            ? 'Salvando...'
                            : (_isEdicao
                                ? 'Salvar Alterações'
                                : 'Cadastrar Inscrição'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSectionHeader extends StatelessWidget {
  const _FormSectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: const Color(0xFF0B3D91).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: const Color(0xFF0B3D91)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OpcaoCursoFormCard extends StatelessWidget {
  const _OpcaoCursoFormCard({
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
                    fontSize: 15,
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
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _FormTag(label: opcao.turno),
                    _FormTag(label: opcao.modalidade),
                    _FormTag(label: opcao.tipoBolsa, highlighted: true),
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

class _FormTag extends StatelessWidget {
  const _FormTag({required this.label, this.highlighted = false});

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
