import 'dart:async';

import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';
import 'inscricao_repository.dart';

class InMemoryInscricaoRepository implements InscricaoRepository {
  InMemoryInscricaoRepository({bool seedInitialData = true}) {
    if (seedInitialData) {
      _seed();
    }
  }

  final Map<String, InscricaoProuni> _store = {};
  final StreamController<List<InscricaoProuni>> _controller =
      StreamController<List<InscricaoProuni>>.broadcast();
  int _nextInscricaoSeq = 1;
  int _nextOpcaoSeq = 1;

  void _seed() {
    final now = DateTime.now();
    final seed1 = InscricaoProuni(
      id: 'seed-1',
      nomeCandidato: 'Maria Eduarda Silva',
      cpf: '123.456.789-00',
      notaEnem: 712.4,
      rendaFamiliar: 1320.0,
      sexo: 'F',
      raca: 'Parda',
      uf: 'PE',
      anoConcessao: 2019,
      criadoEm: now.subtract(const Duration(hours: 2)),
      opcoesCurso: const [
        OpcaoCurso(
          id: 'op-seed-1',
          ordemOpcao: 1,
          nomeCurso: 'Sistemas de Informação',
          nomeIes: 'Centro Universitário Tiradentes (UNIT-PE)',
          turno: 'Noturno',
          modalidade: 'PRESENCIAL',
          tipoBolsa: 'BOLSA INTEGRAL',
        ),
        OpcaoCurso(
          id: 'op-seed-2',
          ordemOpcao: 2,
          nomeCurso: 'Ciência da Computação',
          nomeIes: 'Universidade Católica de Pernambuco (UNICAP)',
          turno: 'Matutino',
          modalidade: 'PRESENCIAL',
          tipoBolsa: 'BOLSA INTEGRAL',
        ),
      ],
    );

    final seed2 = InscricaoProuni(
      id: 'seed-2',
      nomeCandidato: 'Lucas Henrique Oliveira',
      cpf: '987.654.321-11',
      notaEnem: 648.9,
      rendaFamiliar: 2450.0,
      sexo: 'M',
      raca: 'Branca',
      uf: 'SP',
      anoConcessao: 2019,
      criadoEm: now.subtract(const Duration(hours: 5)),
      opcoesCurso: const [
        OpcaoCurso(
          id: 'op-seed-3',
          ordemOpcao: 1,
          nomeCurso: 'Engenharia de Software',
          nomeIes: 'Pontifícia Universidade Católica de São Paulo (PUC-SP)',
          turno: 'Noturno',
          modalidade: 'PRESENCIAL',
          tipoBolsa: 'BOLSA PARCIAL 50%',
        ),
        OpcaoCurso(
          id: 'op-seed-4',
          ordemOpcao: 2,
          nomeCurso: 'Análise e Desenvolvimento de Sistemas',
          nomeIes: 'Universidade Nove de Julho (UNINOVE)',
          turno: 'A Distancia',
          modalidade: 'EAD',
          tipoBolsa: 'BOLSA PARCIAL 50%',
        ),
      ],
    );

    _store[seed1.id!] = seed1;
    _store[seed2.id!] = seed2;
    _nextInscricaoSeq = 3;
    _nextOpcaoSeq = 5;
  }

  List<OpcaoCurso> _normalizeOpcoes(List<OpcaoCurso> opcoes) {
    final normalized = opcoes.map((opcao) {
      if (opcao.id != null && opcao.id!.isNotEmpty) {
        return opcao;
      }
      return opcao.copyWith(id: 'op-${_nextOpcaoSeq++}');
    }).toList();
    normalized.sort((a, b) => a.ordemOpcao.compareTo(b.ordemOpcao));
    return normalized;
  }

  List<InscricaoProuni> _sortedSnapshot() {
    final items = _store.values.toList()
      ..sort((a, b) => b.criadoEm.compareTo(a.criadoEm));
    return List<InscricaoProuni>.unmodifiable(items);
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_sortedSnapshot());
    }
  }

  @override
  Stream<List<InscricaoProuni>> listarInscricoes() async* {
    yield _sortedSnapshot();
    yield* _controller.stream;
  }

  @override
  Future<InscricaoProuni?> buscarPorId(String id) async {
    return _store[id];
  }

  @override
  Future<String> criarInscricao(InscricaoProuni inscricao) async {
    final id = (inscricao.id != null && inscricao.id!.isNotEmpty)
        ? inscricao.id!
        : 'insc-${_nextInscricaoSeq++}';
    final normalizedOpcoes = _normalizeOpcoes(inscricao.opcoesCurso);
    _store[id] = inscricao.copyWith(
      id: id,
      opcoesCurso: normalizedOpcoes,
    );
    _emit();
    return id;
  }

  @override
  Future<void> atualizarInscricao(InscricaoProuni inscricao) async {
    final id = inscricao.id;
    if (id == null || id.isEmpty || !_store.containsKey(id)) {
      throw StateError('Inscrição não encontrada para atualização: $id');
    }
    final normalizedOpcoes = _normalizeOpcoes(inscricao.opcoesCurso);
    _store[id] = inscricao.copyWith(opcoesCurso: normalizedOpcoes);
    _emit();
  }

  @override
  Future<void> deletarInscricao(String id) async {
    _store.remove(id);
    _emit();
  }

  @override
  Future<void> adicionarOpcaoCurso(String inscricaoId, OpcaoCurso opcao) async {
    final existing = _store[inscricaoId];
    if (existing == null) {
      throw StateError('Inscrição não encontrada: $inscricaoId');
    }
    final updatedOpcoes = _normalizeOpcoes([...existing.opcoesCurso, opcao]);
    _store[inscricaoId] = existing.copyWith(opcoesCurso: updatedOpcoes);
    _emit();
  }

  @override
  Future<void> atualizarOpcaoCurso(String inscricaoId, OpcaoCurso opcao) async {
    final existing = _store[inscricaoId];
    if (existing == null) {
      throw StateError('Inscrição não encontrada: $inscricaoId');
    }
    final opcaoId = opcao.id;
    if (opcaoId == null || opcaoId.isEmpty) {
      throw ArgumentError('ID da opção de curso é obrigatório.');
    }
    final index = existing.opcoesCurso.indexWhere((o) => o.id == opcaoId);
    if (index == -1) {
      throw StateError('Opção de curso não encontrada: $opcaoId');
    }
    final updated = List<OpcaoCurso>.from(existing.opcoesCurso);
    updated[index] = opcao;
    updated.sort((a, b) => a.ordemOpcao.compareTo(b.ordemOpcao));
    _store[inscricaoId] = existing.copyWith(opcoesCurso: updated);
    _emit();
  }

  @override
  Future<void> removerOpcaoCurso(String inscricaoId, String opcaoId) async {
    final existing = _store[inscricaoId];
    if (existing == null) {
      throw StateError('Inscrição não encontrada: $inscricaoId');
    }
    final updated = existing.opcoesCurso
        .where((o) => o.id != opcaoId)
        .toList()
      ..sort((a, b) => a.ordemOpcao.compareTo(b.ordemOpcao));
    _store[inscricaoId] = existing.copyWith(opcoesCurso: updated);
    _emit();
  }

  void dispose() {
    _controller.close();
  }
}
