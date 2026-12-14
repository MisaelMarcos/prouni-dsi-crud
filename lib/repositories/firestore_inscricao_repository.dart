import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';
import 'inscricao_repository.dart';

class FirestoreInscricaoRepository implements InscricaoRepository {
  FirestoreInscricaoRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _inscricoesRef =>
      _firestore.collection('inscricoes');

  CollectionReference<Map<String, dynamic>> _opcoesRef(String inscricaoId) =>
      _inscricoesRef.doc(inscricaoId).collection('opcoes_curso');

  Map<String, dynamic> _toFirestoreInscricao(InscricaoProuni inscricao) {
    final data = inscricao.toMap()..remove('id');
    data['criadoEm'] = Timestamp.fromDate(inscricao.criadoEm);
    return data;
  }

  Map<String, dynamic> _toFirestoreOpcao(OpcaoCurso opcao) {
    return opcao.toMap()..remove('id');
  }

  InscricaoProuni _fromFirestoreInscricao(
    DocumentSnapshot<Map<String, dynamic>> doc,
    List<OpcaoCurso> opcoes,
  ) {
    final data = Map<String, dynamic>.from(doc.data() ?? const {});
    final rawCriadoEm = data['criadoEm'];
    if (rawCriadoEm is Timestamp) {
      data['criadoEm'] = rawCriadoEm.toDate();
    }
    return InscricaoProuni.fromMap(
      data,
      id: doc.id,
      opcoesCurso: opcoes,
    );
  }

  Future<List<OpcaoCurso>> _carregarOpcoes(String inscricaoId) async {
    final opcoesSnapshot = await _opcoesRef(inscricaoId)
        .orderBy('ordemOpcao')
        .get();
    return opcoesSnapshot.docs
        .map((doc) => OpcaoCurso.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  @override
  Stream<List<InscricaoProuni>> listarInscricoes() {
    return _inscricoesRef
        .orderBy('criadoEm', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final futures = snapshot.docs.map((doc) async {
        final opcoes = await _carregarOpcoes(doc.id);
        return _fromFirestoreInscricao(doc, opcoes);
      });
      return Future.wait(futures);
    });
  }

  @override
  Future<InscricaoProuni?> buscarPorId(String id) async {
    final doc = await _inscricoesRef.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    final opcoes = await _carregarOpcoes(doc.id);
    return _fromFirestoreInscricao(doc, opcoes);
  }

  @override
  Future<String> criarInscricao(InscricaoProuni inscricao) async {
    final docRef = (inscricao.id != null && inscricao.id!.isNotEmpty)
        ? _inscricoesRef.doc(inscricao.id)
        : _inscricoesRef.doc();

    final batch = _firestore.batch();
    batch.set(docRef, _toFirestoreInscricao(inscricao));

    for (final opcao in inscricao.opcoesCurso) {
      final opcaoRef = (opcao.id != null && opcao.id!.isNotEmpty)
          ? _opcoesRef(docRef.id).doc(opcao.id)
          : _opcoesRef(docRef.id).doc();
      batch.set(opcaoRef, _toFirestoreOpcao(opcao));
    }

    await batch.commit();
    return docRef.id;
  }

  @override
  Future<void> atualizarInscricao(InscricaoProuni inscricao) async {
    final inscricaoId = inscricao.id;
    if (inscricaoId == null || inscricaoId.isEmpty) {
      throw ArgumentError('ID da inscrição é obrigatório para atualização.');
    }

    final existingOpcoes = await _opcoesRef(inscricaoId).get();
    final incomingIds = inscricao.opcoesCurso
        .map((o) => o.id)
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();

    final batch = _firestore.batch();
    batch.update(
      _inscricoesRef.doc(inscricaoId),
      _toFirestoreInscricao(inscricao),
    );

    for (final doc in existingOpcoes.docs) {
      if (!incomingIds.contains(doc.id)) {
        batch.delete(doc.reference);
      }
    }

    for (final opcao in inscricao.opcoesCurso) {
      final opcaoRef = (opcao.id != null && opcao.id!.isNotEmpty)
          ? _opcoesRef(inscricaoId).doc(opcao.id)
          : _opcoesRef(inscricaoId).doc();
      batch.set(opcaoRef, _toFirestoreOpcao(opcao));
    }

    await batch.commit();
  }

  @override
  Future<void> deletarInscricao(String id) async {
    final opcoesSnapshot = await _opcoesRef(id).get();
    final batch = _firestore.batch();

    for (final doc in opcoesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_inscricoesRef.doc(id));

    await batch.commit();
  }

  @override
  Future<void> adicionarOpcaoCurso(String inscricaoId, OpcaoCurso opcao) async {
    final opcaoRef = (opcao.id != null && opcao.id!.isNotEmpty)
        ? _opcoesRef(inscricaoId).doc(opcao.id)
        : _opcoesRef(inscricaoId).doc();
    final batch = _firestore.batch();
    batch.set(opcaoRef, _toFirestoreOpcao(opcao));
    batch.update(_inscricoesRef.doc(inscricaoId), {
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  @override
  Future<void> atualizarOpcaoCurso(String inscricaoId, OpcaoCurso opcao) async {
    final opcaoId = opcao.id;
    if (opcaoId == null || opcaoId.isEmpty) {
      throw ArgumentError('ID da opção de curso é obrigatório para atualização.');
    }
    final batch = _firestore.batch();
    batch.update(_opcoesRef(inscricaoId).doc(opcaoId), _toFirestoreOpcao(opcao));
    batch.update(_inscricoesRef.doc(inscricaoId), {
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  @override
  Future<void> removerOpcaoCurso(String inscricaoId, String opcaoId) async {
    final batch = _firestore.batch();
    batch.delete(_opcoesRef(inscricaoId).doc(opcaoId));
    batch.update(_inscricoesRef.doc(inscricaoId), {
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
