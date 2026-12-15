import 'package:flutter/material.dart';

import '../models/inscricao_prouni.dart';
import '../models/usuario_perfil.dart';
import '../repositories/auth_repository.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({
    super.key,
    required this.authRepository,
    required this.usuario,
  });

  final AuthRepository authRepository;
  final UsuarioPerfil usuario;

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeController;

  late UsuarioPerfil _perfilAtual;
  String? _ufSelecionada;
  bool _salvando = false;
  bool _saindo = false;
  String? _mensagemErro;

  @override
  void initState() {
    super.initState();
    _perfilAtual = widget.usuario;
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
      );
      if (!mounted) return;
      setState(() => _perfilAtual = atualizado);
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
    final ocupado = _salvando || _saindo;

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
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundColor: const Color(0xFF0B3D91),
                              child: Text(
                                _perfilAtual.iniciais,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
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
