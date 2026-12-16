import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/usuario_perfil.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance {
    _authSubscription = _auth.userChanges().listen((user) async {
      if (_emCadastro) return;
      final perfil = await _carregarPerfilDoUsuario(user);
      _usuarioAtual = perfil;
      if (!_controller.isClosed) {
        _controller.add(perfil);
      }
    });
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final StreamController<UsuarioPerfil?> _controller =
      StreamController<UsuarioPerfil?>.broadcast();
  late final StreamSubscription<User?> _authSubscription;

  UsuarioPerfil? _usuarioAtual;
  bool _emCadastro = false;

  CollectionReference<Map<String, dynamic>> get _usuariosRef =>
      _firestore.collection('usuarios');

  @override
  UsuarioPerfil? get usuarioAtual => _usuarioAtual;

  @override
  Stream<UsuarioPerfil?> get usuarioAtualStream async* {
    if (_usuarioAtual != null) {
      yield _usuarioAtual;
    } else {
      final inicial = await _carregarPerfilDoUsuario(_auth.currentUser);
      _usuarioAtual = inicial;
      yield inicial;
    }
    yield* _controller.stream;
  }

  Future<UsuarioPerfil?> _carregarPerfilDoUsuario(User? user) async {
    if (user == null) return null;

    final nomeFallback = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (_usuarioAtual?.uid == user.uid && _usuarioAtual!.nome.isNotEmpty
            ? _usuarioAtual!.nome
            : (user.email?.split('@').first ?? 'Usuário'));
    final emailFallback = user.email ?? '';
    final ufFallback = _usuarioAtual?.uid == user.uid ? _usuarioAtual?.uf : null;
    final fotoFallback = (user.photoURL?.trim().isNotEmpty ?? false)
        ? user.photoURL!.trim()
        : (_usuarioAtual?.uid == user.uid ? _usuarioAtual?.fotoUrl : null);
    final criadoEmFallback = user.metadata.creationTime ?? DateTime.now();

    try {
      final doc = await _usuariosRef.doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = Map<String, dynamic>.from(doc.data()!);
        final rawCriadoEm = data['criadoEm'];
        if (rawCriadoEm is Timestamp) {
          data['criadoEm'] = rawCriadoEm.toDate();
        }
        final perfil = UsuarioPerfil.fromMap(data, uid: user.uid);
        return perfil.copyWith(
          nome: perfil.nome.isNotEmpty ? perfil.nome : nomeFallback,
          email: perfil.email.isNotEmpty ? perfil.email : emailFallback,
          fotoUrl: (perfil.fotoUrl?.isNotEmpty ?? false)
              ? perfil.fotoUrl
              : fotoFallback,
        );
      }
    } catch (_) {
      // Fallback seguro para os dados da conta autenticada caso a leitura falhe.
    }

    return UsuarioPerfil(
      uid: user.uid,
      nome: nomeFallback,
      email: emailFallback,
      uf: ufFallback,
      fotoUrl: fotoFallback,
      criadoEm: criadoEmFallback,
    );
  }

  String _traduzirErroAuth(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-credential' => 'E-mail ou senha incorretos. Verifique seus dados.',
      'user-not-found' => 'Nenhuma conta encontrada com este e-mail.',
      'wrong-password' => 'Senha incorreta. Tente novamente.',
      'email-already-in-use' => 'Este e-mail já está cadastrado. Tente entrar.',
      'weak-password' => 'A senha deve ter pelo menos 6 caracteres.',
      'invalid-email' => 'Informe um endereço de e-mail válido.',
      'too-many-requests' =>
        'Muitas tentativas seguidas. Aguarde alguns instantes e tente novamente.',
      'operation-not-allowed' =>
        'Este método de acesso não está disponível no momento.',
      'network-request-failed' =>
        'Sem conexão com a internet. Verifique sua rede e tente novamente.',
      'user-disabled' => 'Esta conta foi desativada.',
      _ => 'Não foi possível concluir a autenticação. Tente novamente.',
    };
  }

  @override
  Future<UsuarioPerfil> entrar({
    required String email,
    required String senha,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: senha,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Não foi possível acessar sua conta.');
      }
      final perfil = await _carregarPerfilDoUsuario(user) ??
          UsuarioPerfil(
            uid: user.uid,
            nome: user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : (email.trim().split('@').first),
            email: user.email ?? email.trim(),
            fotoUrl: user.photoURL?.trim().isNotEmpty == true
                ? user.photoURL!.trim()
                : null,
          );
      _usuarioAtual = perfil;
      if (!_controller.isClosed) {
        _controller.add(perfil);
      }
      return perfil;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_traduzirErroAuth(e));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Ocorreu um erro inesperado ao entrar. Tente novamente.',
      );
    }
  }

  @override
  Future<UsuarioPerfil> cadastrar({
    required String nome,
    required String email,
    required String senha,
    String? uf,
    String? fotoUrl,
  }) async {
    _emCadastro = true;
    try {
      final nomeLimpo = nome.trim();
      final emailLimpo = email.trim();
      final ufLimpa = (uf != null && uf.trim().isNotEmpty) ? uf.trim() : null;
      final fotoLimpa = (fotoUrl != null && fotoUrl.trim().isNotEmpty)
          ? fotoUrl.trim()
          : null;

      final credential = await _auth.createUserWithEmailAndPassword(
        email: emailLimpo,
        password: senha,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Não foi possível criar sua conta.');
      }

      await user.updateDisplayName(nomeLimpo);
      if (fotoLimpa != null) {
        try {
          await user.updatePhotoURL(fotoLimpa);
        } catch (_) {
          // Mantém o cadastro mesmo se a atualização da foto na conta falhar.
        }
      }

      final perfil = UsuarioPerfil(
        uid: user.uid,
        nome: nomeLimpo,
        email: user.email ?? emailLimpo,
        uf: ufLimpa,
        fotoUrl: fotoLimpa,
        criadoEm: user.metadata.creationTime ?? DateTime.now(),
      );

      try {
        await _usuariosRef.doc(user.uid).set(perfil.toMap());
      } catch (_) {
        // O cadastro da conta permanece válido mesmo se o salvamento complementar falhar.
      }

      _usuarioAtual = perfil;
      if (!_controller.isClosed) {
        _controller.add(perfil);
      }
      return perfil;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_traduzirErroAuth(e));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Ocorreu um erro inesperado ao criar sua conta. Tente novamente.',
      );
    } finally {
      _emCadastro = false;
    }
  }

  @override
  Future<UsuarioPerfil> atualizarPerfil({
    required String nome,
    String? uf,
    String? fotoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Sua sessão expirou. Entre novamente.');
    }

    final nomeLimpo = nome.trim();
    final ufLimpa = (uf != null && uf.trim().isNotEmpty) ? uf.trim() : null;
    final novaFoto =
        (fotoUrl != null && fotoUrl.trim().isNotEmpty) ? fotoUrl.trim() : null;
    final fotoLimpa = novaFoto ??
        (_usuarioAtual?.fotoUrl ??
            (user.photoURL?.trim().isNotEmpty == true
                ? user.photoURL!.trim()
                : null));

    try {
      await user.updateDisplayName(nomeLimpo);
      if (novaFoto != null) {
        try {
          await user.updatePhotoURL(novaFoto);
        } catch (_) {
          // Mantém a atualização mesmo se a foto na conta demorar a refletir.
        }
      }

      final atualizado = UsuarioPerfil(
        uid: user.uid,
        nome: nomeLimpo,
        email: user.email ?? _usuarioAtual?.email ?? '',
        uf: ufLimpa,
        fotoUrl: fotoLimpa,
        criadoEm: _usuarioAtual?.criadoEm ??
            user.metadata.creationTime ??
            DateTime.now(),
      );

      try {
        await _usuariosRef
            .doc(user.uid)
            .set(atualizado.toMap(), SetOptions(merge: true));
      } catch (_) {
        // Mantém a atualização local imediata mesmo se a gravação complementar falhar.
      }

      _usuarioAtual = atualizado;
      if (!_controller.isClosed) {
        _controller.add(atualizado);
      }
      return atualizado;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_traduzirErroAuth(e));
    } catch (_) {
      throw const AuthException(
        'Não foi possível atualizar seu perfil. Tente novamente.',
      );
    }
  }

  @override
  Future<void> sair() async {
    await _auth.signOut();
    _usuarioAtual = null;
    if (!_controller.isClosed) {
      _controller.add(null);
    }
  }

  void dispose() {
    _authSubscription.cancel();
    _controller.close();
  }
}
