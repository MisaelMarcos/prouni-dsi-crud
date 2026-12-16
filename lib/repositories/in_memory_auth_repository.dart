import 'dart:async';

import '../models/usuario_perfil.dart';
import 'auth_repository.dart';

class _ContaLocal {
  _ContaLocal({
    required this.perfil,
    required this.senha,
  });

  UsuarioPerfil perfil;
  final String senha;
}

class InMemoryAuthRepository implements AuthRepository {
  final Map<String, _ContaLocal> _contasPorEmail = {};
  final StreamController<UsuarioPerfil?> _controller =
      StreamController<UsuarioPerfil?>.broadcast();

  UsuarioPerfil? _usuarioAtual;
  int _nextUidSeq = 1;

  @override
  UsuarioPerfil? get usuarioAtual => _usuarioAtual;

  @override
  Stream<UsuarioPerfil?> get usuarioAtualStream async* {
    yield _usuarioAtual;
    yield* _controller.stream;
  }

  void _emitir(UsuarioPerfil? usuario) {
    _usuarioAtual = usuario;
    if (!_controller.isClosed) {
      _controller.add(usuario);
    }
  }

  @override
  Future<UsuarioPerfil> entrar({
    required String email,
    required String senha,
  }) async {
    final emailNormalizado = email.trim().toLowerCase();
    final conta = _contasPorEmail[emailNormalizado];
    if (conta == null || conta.senha != senha) {
      throw const AuthException('E-mail ou senha incorretos. Verifique seus dados.');
    }

    _emitir(conta.perfil);
    return conta.perfil;
  }

  @override
  Future<UsuarioPerfil> cadastrar({
    required String nome,
    required String email,
    required String senha,
    String? uf,
    String? fotoUrl,
  }) async {
    final nomeLimpo = nome.trim();
    final emailLimpo = email.trim();
    final emailNormalizado = emailLimpo.toLowerCase();
    final ufLimpa = (uf != null && uf.trim().isNotEmpty) ? uf.trim() : null;
    final fotoLimpa = (fotoUrl != null && fotoUrl.trim().isNotEmpty)
        ? fotoUrl.trim()
        : null;

    if (nomeLimpo.isEmpty) {
      throw const AuthException('Informe seu nome completo.');
    }
    if (!emailNormalizado.contains('@')) {
      throw const AuthException('Informe um endereço de e-mail válido.');
    }
    if (senha.length < 6) {
      throw const AuthException('A senha deve ter pelo menos 6 caracteres.');
    }
    if (_contasPorEmail.containsKey(emailNormalizado)) {
      throw const AuthException('Este e-mail já está cadastrado. Tente entrar.');
    }

    final perfil = UsuarioPerfil(
      uid: 'local-user-${_nextUidSeq++}',
      nome: nomeLimpo,
      email: emailLimpo,
      uf: ufLimpa,
      fotoUrl: fotoLimpa,
      criadoEm: DateTime.now(),
    );

    _contasPorEmail[emailNormalizado] = _ContaLocal(
      perfil: perfil,
      senha: senha,
    );

    _emitir(perfil);
    return perfil;
  }

  @override
  Future<UsuarioPerfil> atualizarPerfil({
    required String nome,
    String? uf,
    String? fotoUrl,
  }) async {
    final atual = _usuarioAtual;
    if (atual == null) {
      throw const AuthException('Sua sessão expirou. Entre novamente.');
    }

    final nomeLimpo = nome.trim();
    if (nomeLimpo.isEmpty) {
      throw const AuthException('Informe seu nome completo.');
    }
    final ufLimpa = (uf != null && uf.trim().isNotEmpty) ? uf.trim() : null;
    final fotoLimpa = (fotoUrl != null && fotoUrl.trim().isNotEmpty)
        ? fotoUrl.trim()
        : atual.fotoUrl;

    final atualizado = atual.copyWith(
      nome: nomeLimpo,
      uf: ufLimpa,
      clearUf: ufLimpa == null,
      fotoUrl: fotoLimpa,
    );

    final conta = _contasPorEmail[atual.email.toLowerCase()];
    if (conta != null) {
      conta.perfil = atualizado;
    }

    _emitir(atualizado);
    return atualizado;
  }

  @override
  Future<void> sair() async {
    _emitir(null);
  }

  void dispose() {
    _controller.close();
  }
}
