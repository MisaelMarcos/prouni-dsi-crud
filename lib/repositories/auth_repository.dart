import '../models/usuario_perfil.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  Stream<UsuarioPerfil?> get usuarioAtualStream;

  UsuarioPerfil? get usuarioAtual;

  Future<UsuarioPerfil> entrar({
    required String email,
    required String senha,
  });

  Future<UsuarioPerfil> cadastrar({
    required String nome,
    required String email,
    required String senha,
    String? uf,
    String? fotoUrl,
  });

  Future<UsuarioPerfil> atualizarPerfil({
    required String nome,
    String? uf,
    String? fotoUrl,
  });

  Future<void> sair();
}
