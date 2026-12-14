import '../models/inscricao_prouni.dart';
import '../models/opcao_curso.dart';

abstract class InscricaoRepository {
  Stream<List<InscricaoProuni>> listarInscricoes();

  Future<InscricaoProuni?> buscarPorId(String id);

  Future<String> criarInscricao(InscricaoProuni inscricao);

  Future<void> atualizarInscricao(InscricaoProuni inscricao);

  Future<void> deletarInscricao(String id);

  Future<void> adicionarOpcaoCurso(String inscricaoId, OpcaoCurso opcao);

  Future<void> atualizarOpcaoCurso(String inscricaoId, OpcaoCurso opcao);

  Future<void> removerOpcaoCurso(String inscricaoId, String opcaoId);
}
