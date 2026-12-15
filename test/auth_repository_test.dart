import 'package:flutter_test/flutter_test.dart';
import 'package:prouni_dsi/models/usuario_perfil.dart';
import 'package:prouni_dsi/repositories/auth_repository.dart';
import 'package:prouni_dsi/repositories/in_memory_auth_repository.dart';

void main() {
  group('UsuarioPerfil — Serialização', () {
    test('toMap e fromMap preservam todos os campos', () {
      final criadoEm = DateTime.utc(2026, 12, 15, 10, 30);
      final original = UsuarioPerfil(
        uid: 'uid-123',
        nome: 'Marcos Silva',
        email: 'marcos@exemplo.com',
        uf: 'PE',
        criadoEm: criadoEm,
      );

      final map = original.toMap();
      final restaurado = UsuarioPerfil.fromMap(map, uid: 'uid-123');

      expect(restaurado.uid, original.uid);
      expect(restaurado.nome, original.nome);
      expect(restaurado.email, original.email);
      expect(restaurado.uf, original.uf);
      expect(restaurado.criadoEm.toUtc(), criadoEm);
      expect(restaurado.primeiroNome, 'Marcos');
      expect(restaurado.iniciais, 'MS');
    });

    test('fromMap trata UF nula ou vazia corretamente', () {
      final restaurado = UsuarioPerfil.fromMap(
        {
          'nome': 'Ana',
          'email': 'ana@exemplo.com',
          'uf': '',
        },
        uid: 'uid-456',
      );

      expect(restaurado.uid, 'uid-456');
      expect(restaurado.nome, 'Ana');
      expect(restaurado.uf, isNull);
      expect(restaurado.iniciais, 'A');
    });
  });

  group('InMemoryAuthRepository — Autenticação e Perfil', () {
    late InMemoryAuthRepository authRepository;

    setUp(() {
      authRepository = InMemoryAuthRepository();
    });

    tearDown(() {
      authRepository.dispose();
    });

    test('cadastrar cria usuário, autentica e emite no stream', () async {
      expect(authRepository.usuarioAtual, isNull);
      expect(await authRepository.usuarioAtualStream.first, isNull);

      final perfil = await authRepository.cadastrar(
        nome: 'Maria Clara',
        email: 'maria@exemplo.com',
        senha: 'segredo123',
        uf: 'PE',
      );

      expect(perfil.nome, 'Maria Clara');
      expect(perfil.email, 'maria@exemplo.com');
      expect(perfil.uf, 'PE');
      expect(authRepository.usuarioAtual?.uid, perfil.uid);
      expect((await authRepository.usuarioAtualStream.first)?.uid, perfil.uid);
    });

    test('sair encerra sessão e entrar autentica novamente', () async {
      await authRepository.cadastrar(
        nome: 'João Pedro',
        email: 'joao@exemplo.com',
        senha: 'senha123',
      );

      await authRepository.sair();
      expect(authRepository.usuarioAtual, isNull);
      expect(await authRepository.usuarioAtualStream.first, isNull);

      final autenticado = await authRepository.entrar(
        email: 'JOAO@exemplo.com',
        senha: 'senha123',
      );
      expect(autenticado.nome, 'João Pedro');
      expect(authRepository.usuarioAtual?.email, 'joao@exemplo.com');
    });

    test('atualizarPerfil atualiza nome e UF do usuário autenticado', () async {
      await authRepository.cadastrar(
        nome: 'Carla Lima',
        email: 'carla@exemplo.com',
        senha: 'senha123',
        uf: 'BA',
      );

      final atualizado = await authRepository.atualizarPerfil(
        nome: 'Carla Lima Souza',
        uf: 'SP',
      );

      expect(atualizado.nome, 'Carla Lima Souza');
      expect(atualizado.uf, 'SP');
      expect(authRepository.usuarioAtual?.nome, 'Carla Lima Souza');
      expect(authRepository.usuarioAtual?.uf, 'SP');
    });

    test('entrar e cadastrar lançam AuthException para credenciais inválidas',
        () async {
      await authRepository.cadastrar(
        nome: 'Lucas',
        email: 'lucas@exemplo.com',
        senha: 'senha123',
      );

      await expectLater(
        authRepository.cadastrar(
          nome: 'Outro Lucas',
          email: 'lucas@exemplo.com',
          senha: 'outrasenha',
        ),
        throwsA(isA<AuthException>()),
      );

      await authRepository.sair();

      await expectLater(
        authRepository.entrar(
          email: 'lucas@exemplo.com',
          senha: 'errada',
        ),
        throwsA(isA<AuthException>()),
      );

      await expectLater(
        authRepository.entrar(
          email: 'inexistente@exemplo.com',
          senha: 'senha123',
        ),
        throwsA(isA<AuthException>()),
      );
    });
  });
}
