import 'package:flutter_test/flutter_test.dart';
import 'package:prouni_dsi/models/inscricao_prouni.dart';
import 'package:prouni_dsi/models/opcao_curso.dart';
import 'package:prouni_dsi/repositories/in_memory_inscricao_repository.dart';

void main() {
  group('OpcaoCurso e InscricaoProuni — Serialização e Regras', () {
    test('OpcaoCurso toMap e fromMap preservam todos os campos', () {
      const original = OpcaoCurso(
        id: 'op-1',
        ordemOpcao: 1,
        nomeCurso: 'Sistemas de Informação',
        nomeIes: 'UFRPE / UNICAP',
        turno: 'Noturno',
        modalidade: 'PRESENCIAL',
        tipoBolsa: 'BOLSA INTEGRAL',
      );

      final map = original.toMap();
      final restaurado = OpcaoCurso.fromMap(map);

      expect(restaurado, equals(original));
    });

    test('InscricaoProuni toMap e fromMap preservam entidade forte e fracas', () {
      final criadoEm = DateTime.utc(2026, 5, 10, 14, 30);
      final original = InscricaoProuni(
        id: 'insc-10',
        nomeCandidato: 'Ana Beatriz Souza',
        cpf: '111.222.333-44',
        notaEnem: 705.2,
        rendaFamiliar: 1500.0,
        sexo: 'F',
        raca: 'Preta',
        uf: 'PE',
        anoConcessao: 2019,
        criadoEm: criadoEm,
        opcoesCurso: const [
          OpcaoCurso(
            id: 'op-10',
            ordemOpcao: 1,
            nomeCurso: 'Medicina',
            nomeIes: 'Faculdade Pernambucana de Saúde',
            turno: 'Integral',
            modalidade: 'PRESENCIAL',
            tipoBolsa: 'BOLSA INTEGRAL',
          ),
        ],
      );

      final map = original.toMap(includeOpcoes: true);
      final restaurado = InscricaoProuni.fromMap(map);

      expect(restaurado.id, original.id);
      expect(restaurado.nomeCandidato, original.nomeCandidato);
      expect(restaurado.cpf, original.cpf);
      expect(restaurado.notaEnem, original.notaEnem);
      expect(restaurado.rendaFamiliar, original.rendaFamiliar);
      expect(restaurado.sexo, original.sexo);
      expect(restaurado.raca, original.raca);
      expect(restaurado.uf, original.uf);
      expect(restaurado.anoConcessao, original.anoConcessao);
      expect(restaurado.criadoEm.toUtc(), criadoEm);
      expect(restaurado.opcoesCurso.length, 1);
      expect(restaurado.opcoesCurso.first, original.opcoesCurso.first);
    });

    test('Regra elegibilidadeBolsa segue referência Prouni 2021 (SM R\$ 1100)', () {
      final integralLimite = InscricaoProuni(
        nomeCandidato: 'Candidato Integral',
        cpf: '000.000.000-01',
        notaEnem: 650,
        rendaFamiliar: 1650.0,
        sexo: 'F',
        raca: 'Parda',
        uf: 'PE',
      );
      final parcialLimite = integralLimite.copyWith(rendaFamiliar: 3300.0);
      final acimaLimite = integralLimite.copyWith(rendaFamiliar: 3300.01);

      expect(
        integralLimite.elegibilidadeBolsa,
        'Elegível: Bolsa Integral (100%)',
      );
      expect(
        parcialLimite.elegibilidadeBolsa,
        'Elegível: Bolsa Parcial (50%)',
      );
      expect(
        acimaLimite.elegibilidadeBolsa,
        'Acima do limite de renda',
      );
    });
  });

  group('InMemoryInscricaoRepository — CRUD e Exclusão em Cascata', () {
    late InMemoryInscricaoRepository repository;

    setUp(() {
      repository = InMemoryInscricaoRepository(seedInitialData: true);
    });

    tearDown(() {
      repository.dispose();
    });

    test('Inicia com 2 registros de seed no stream', () async {
      final lista = await repository.listarInscricoes().first;
      expect(lista.length, 2);
      expect(lista.every((i) => i.opcoesCurso.isNotEmpty), isTrue);
    });

    test('Cria, busca, atualiza e gerencia opções de curso (entidades fracas)',
        () async {
      final nova = InscricaoProuni(
        nomeCandidato: 'Carlos Eduardo Lima',
        cpf: '222.333.444-55',
        notaEnem: 690.0,
        rendaFamiliar: 1200.0,
        sexo: 'M',
        raca: 'Branca',
        uf: 'BA',
        opcoesCurso: const [
          OpcaoCurso(
            ordemOpcao: 1,
            nomeCurso: 'Direito',
            nomeIes: 'UCSAL',
            turno: 'Matutino',
            modalidade: 'PRESENCIAL',
            tipoBolsa: 'BOLSA INTEGRAL',
          ),
        ],
      );

      final id = await repository.criarInscricao(nova);
      final criada = await repository.buscarPorId(id);

      expect(criada, isNotNull);
      expect(criada!.nomeCandidato, 'Carlos Eduardo Lima');
      expect(criada.opcoesCurso.length, 1);
      expect(criada.opcoesCurso.first.id, isNotNull);

      await repository.adicionarOpcaoCurso(
        id,
        const OpcaoCurso(
          ordemOpcao: 2,
          nomeCurso: 'Administração',
          nomeIes: 'UNIFACS',
          turno: 'Noturno',
          modalidade: 'EAD',
          tipoBolsa: 'BOLSA PARCIAL 50%',
        ),
      );

      final comDuasOpcoes = await repository.buscarPorId(id);
      expect(comDuasOpcoes!.opcoesCurso.length, 2);

      final segundaOpcao = comDuasOpcoes.opcoesCurso[1];
      await repository.atualizarOpcaoCurso(
        id,
        segundaOpcao.copyWith(nomeCurso: 'Economia'),
      );

      final aposAtualizarOpcao = await repository.buscarPorId(id);
      expect(aposAtualizarOpcao!.opcoesCurso[1].nomeCurso, 'Economia');

      await repository.removerOpcaoCurso(id, segundaOpcao.id!);
      final aposRemoverOpcao = await repository.buscarPorId(id);
      expect(aposRemoverOpcao!.opcoesCurso.length, 1);

      await repository.atualizarInscricao(
        aposRemoverOpcao.copyWith(uf: 'PE', notaEnem: 720.0),
      );
      final aposAtualizarInscricao = await repository.buscarPorId(id);
      expect(aposAtualizarInscricao!.uf, 'PE');
      expect(aposAtualizarInscricao.notaEnem, 720.0);
    });

    test('deletarInscricao remove entidade forte e todas as entidades fracas',
        () async {
      final id = await repository.criarInscricao(
        InscricaoProuni(
          nomeCandidato: 'Fernanda Alves',
          cpf: '333.444.555-66',
          notaEnem: 660.0,
          rendaFamiliar: 1800.0,
          sexo: 'F',
          raca: 'Parda',
          uf: 'CE',
          opcoesCurso: const [
            OpcaoCurso(
              ordemOpcao: 1,
              nomeCurso: 'Enfermagem',
              nomeIes: 'UNIFOR',
              turno: 'Integral',
              modalidade: 'PRESENCIAL',
              tipoBolsa: 'BOLSA PARCIAL 50%',
            ),
            OpcaoCurso(
              ordemOpcao: 2,
              nomeCurso: 'Fisioterapia',
              nomeIes: 'Estácio FIC',
              turno: 'Noturno',
              modalidade: 'PRESENCIAL',
              tipoBolsa: 'BOLSA PARCIAL 50%',
            ),
          ],
        ),
      );

      expect(await repository.buscarPorId(id), isNotNull);

      await repository.deletarInscricao(id);

      expect(await repository.buscarPorId(id), isNull);
      final listaAtual = await repository.listarInscricoes().first;
      expect(listaAtual.any((item) => item.id == id), isFalse);
    });
  });
}
