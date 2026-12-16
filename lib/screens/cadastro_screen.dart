import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/inscricao_prouni.dart';
import '../repositories/auth_repository.dart';
import '../repositories/storage_repository.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({
    super.key,
    required this.authRepository,
    required this.storageRepository,
  });

  final AuthRepository authRepository;
  final StorageRepository storageRepository;

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  String? _ufSelecionada;
  Uint8List? _fotoBytes;
  String _fotoContentType = 'image/jpeg';
  bool _ocultarSenha = true;
  bool _ocultarConfirmacao = true;
  bool _carregando = false;
  String? _mensagemErro;

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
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
                    'Escolher foto',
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

  Future<void> _selecionarFoto() async {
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

      setState(() {
        _fotoBytes = bytes;
        _fotoContentType = picked.mimeType ?? 'image/jpeg';
        _mensagemErro = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _mensagemErro =
            'Não foi possível carregar a foto selecionada. Tente novamente.',
      );
    }
  }

  Future<void> _criarConta() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_fotoBytes == null) {
      setState(
        () => _mensagemErro =
            'Adicione uma foto de perfil (câmera ou galeria) para concluir o cadastro.',
      );
      return;
    }

    setState(() {
      _carregando = true;
      _mensagemErro = null;
    });

    try {
      final fotoUrl = await widget.storageRepository.uploadImagem(
        bytes: _fotoBytes!,
        caminhoArquivo:
            'perfis/cadastro_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: _fotoContentType,
      );

      await widget.authRepository.cadastrar(
        nome: _nomeController.text.trim(),
        email: _emailController.text.trim(),
        senha: _senhaController.text,
        uf: _ufSelecionada,
        fotoUrl: fotoUrl,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } on StorageException catch (e) {
      if (!mounted) return;
      setState(() => _mensagemErro = e.message);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _mensagemErro = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _mensagemErro =
            'Não foi possível concluir seu cadastro. Tente novamente.',
      );
    } finally {
      if (mounted) {
        setState(() => _carregando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Criar Conta'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Crie sua conta no Portal Prouni',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Preencha seus dados para acessar inscrições e simulações de bolsa.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF475569),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Center(
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundColor: const Color(0xFF0B3D91)
                                    .withValues(alpha: 0.10),
                                backgroundImage: _fotoBytes != null
                                    ? MemoryImage(_fotoBytes!)
                                    : null,
                                child: _fotoBytes == null
                                    ? const Icon(
                                        Icons.person_outline,
                                        size: 36,
                                        color: Color(0xFF0B3D91),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _carregando ? null : _selecionarFoto,
                                icon: const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  _fotoBytes == null
                                      ? 'Adicionar Foto'
                                      : 'Trocar Foto',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF0B3D91),
                                  side: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (_mensagemErro != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: Colors.red.shade700,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _mensagemErro!,
                                    style: TextStyle(
                                      color: Colors.red.shade900,
                                      fontSize: 13.5,
                                      height: 1.35,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],
                        TextFormField(
                          controller: _nomeController,
                          enabled: !_carregando,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          decoration: const InputDecoration(
                            labelText: 'Nome completo',
                            hintText: 'Ex.: Maria Clara Souza',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) {
                            final texto = value?.trim() ?? '';
                            if (texto.isEmpty) {
                              return 'Informe seu nome completo.';
                            }
                            if (texto.length < 3) {
                              return 'Digite pelo menos 3 caracteres.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          enabled: !_carregando,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'E-mail',
                            hintText: 'seuemail@exemplo.com',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (value) {
                            final texto = value?.trim() ?? '';
                            if (texto.isEmpty) {
                              return 'Informe seu e-mail.';
                            }
                            if (!texto.contains('@') || !texto.contains('.')) {
                              return 'Informe um e-mail válido.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String?>(
                          initialValue: _ufSelecionada,
                          decoration: const InputDecoration(
                            labelText: 'UF (opcional)',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Não informar'),
                            ),
                            ...InscricaoProuni.ufsDisponiveis.map(
                              (uf) => DropdownMenuItem<String?>(
                                value: uf,
                                child: Text(uf),
                              ),
                            ),
                          ],
                          onChanged: _carregando
                              ? null
                              : (value) => setState(() => _ufSelecionada = value),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _senhaController,
                          enabled: !_carregando,
                          obscureText: _ocultarSenha,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            labelText: 'Senha',
                            hintText: 'Mínimo de 6 caracteres',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _ocultarSenha
                                  ? 'Mostrar senha'
                                  : 'Ocultar senha',
                              onPressed: () => setState(
                                () => _ocultarSenha = !_ocultarSenha,
                              ),
                              icon: Icon(
                                _ocultarSenha
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Crie uma senha.';
                            }
                            if (value.length < 6) {
                              return 'A senha deve ter pelo menos 6 caracteres.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _confirmarSenhaController,
                          enabled: !_carregando,
                          obscureText: _ocultarConfirmacao,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _criarConta(),
                          decoration: InputDecoration(
                            labelText: 'Confirmar senha',
                            hintText: 'Repita sua senha',
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            suffixIcon: IconButton(
                              tooltip: _ocultarConfirmacao
                                  ? 'Mostrar senha'
                                  : 'Ocultar senha',
                              onPressed: () => setState(
                                () =>
                                    _ocultarConfirmacao = !_ocultarConfirmacao,
                              ),
                              icon: Icon(
                                _ocultarConfirmacao
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Confirme sua senha.';
                            }
                            if (value != _senhaController.text) {
                              return 'As senhas não conferem.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _carregando ? null : _criarConta,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0B3D91),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: _carregando
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Criar Conta'),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _carregando
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF0B3D91),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Já tem conta? Voltar para entrar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
