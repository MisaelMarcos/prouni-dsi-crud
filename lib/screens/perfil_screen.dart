import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/inscricao_prouni.dart';
import '../models/usuario_perfil.dart';
import '../repositories/auth_repository.dart';
import '../repositories/storage_repository.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({
    super.key,
    required this.authRepository,
    required this.storageRepository,
    required this.usuario,
  });

  final AuthRepository authRepository;
  final StorageRepository storageRepository;
  final UsuarioPerfil usuario;

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeController;

  late UsuarioPerfil _perfilAtual;
  String? _ufSelecionada;
  String? _fotoUrl;
  bool _salvando = false;
  bool _enviandoFoto = false;
  bool _saindo = false;
  String? _mensagemErro;

  @override
  void initState() {
    super.initState();
    _perfilAtual = widget.usuario;
    _fotoUrl = _perfilAtual.fotoUrl;
    _nomeController = TextEditingController(text: _perfilAtual.nome);
    _ufSelecionada =
        InscricaoProuni.ufsDisponiveis.contains(_perfilAtual.uf)
            ? _perfilAtual.uf
            : null;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  Future<void> _salvarAlteracoes() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _salvando = true;
      _mensagemErro = null;
    });

    try {
      final atualizado = await widget.authRepository.atualizarPerfil(
        nome: _nomeController.text.trim(),
        uf: _ufSelecionada,
        fotoUrl: _fotoUrl,
      );
      if (!mounted) return;
      setState(() {
        _perfilAtual = atualizado;
        _fotoUrl = atualizado.fotoUrl ?? _fotoUrl;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alterações do perfil salvas com sucesso.'),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _mensagemErro = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _mensagemErro =
            'Não foi possível salvar as alterações. Tente novamente.',
      );
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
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

  Future<void> _alterarFoto() async {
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
        _enviandoFoto = true;
        _mensagemErro = null;
      });

      final url = await widget.storageRepository.uploadImagem(
        bytes: bytes,
        caminhoArquivo: 'perfis/${widget.usuario.uid}.jpg',
        contentType: picked.mimeType ?? 'image/jpeg',
      );

      final nomeAtual = _nomeController.text.trim().isNotEmpty
          ? _nomeController.text.trim()
          : _perfilAtual.nome;
      final atualizado = await widget.authRepository.atualizarPerfil(
        nome: nomeAtual,
        uf: _ufSelecionada,
        fotoUrl: url,
      );

      if (!mounted) return;
      setState(() {
        _perfilAtual = atualizado;
        _fotoUrl = atualizado.fotoUrl ?? url;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto de perfil atualizada!'),
        ),
      );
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
            'Não foi possível atualizar a foto. Tente novamente.',
      );
    } finally {
      if (mounted) {
        setState(() => _enviandoFoto = false);
      }
    }
  }

  Future<void> _sairDaConta() async {
    setState(() {
      _saindo = true;
      _mensagemErro = null;
    });

    try {
      await widget.authRepository.sair();
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saindo = false;
        _mensagemErro = 'Não foi possível sair da conta. Tente novamente.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ocupado = _salvando || _saindo || _enviandoFoto;
    final temFoto = _fotoUrl != null && _fotoUrl!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Meu Perfil'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Column(
                              children: [
                                CircleAvatar(
                                  radius: 36,
                                  backgroundColor: const Color(0xFF0B3D91),
                                  backgroundImage: temFoto
                                      ? NetworkImage(_fotoUrl!)
                                      : null,
                                  onBackgroundImageError:
                                      temFoto ? (_, __) {} : null,
                                  child: temFoto
                                      ? null
                                      : Text(
                                          _perfilAtual.iniciais,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: ocupado ? null : _alterarFoto,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  icon: _enviandoFoto
                                      ? const SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.camera_alt_outlined,
                                          size: 16,
                                        ),
                                  label: Text(
                                    _enviandoFoto
                                        ? 'Enviando...'
                                        : 'Alterar Foto',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _perfilAtual.nome.isNotEmpty
                                        ? _perfilAtual.nome
                                        : 'Usuário',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _perfilAtual.email,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Divider(color: Color(0xFFE2E8F0)),
                        const SizedBox(height: 20),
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
                          enabled: !ocupado,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nome completo',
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
                          onChanged: ocupado
                              ? null
                              : (value) => setState(() => _ufSelecionada = value),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: ocupado ? null : _salvarAlteracoes,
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
                          icon: _salvando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined, size: 20),
                          label: Text(
                            _salvando ? 'Salvando...' : 'Salvar Alterações',
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: ocupado ? null : _sairDaConta,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                            side: BorderSide(color: Colors.red.shade300),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: _saindo
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.red.shade700,
                                  ),
                                )
                              : const Icon(Icons.logout_rounded, size: 20),
                          label: const Text('Sair da Conta'),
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
