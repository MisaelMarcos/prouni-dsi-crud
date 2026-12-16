import 'dart:typed_data';

class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class StorageRepository {
  bool get isConfigured;

  Future<String> uploadImagem({
    required Uint8List bytes,
    required String caminhoArquivo,
    String contentType = 'image/jpeg',
  });
}
