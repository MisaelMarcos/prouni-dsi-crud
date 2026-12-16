import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'storage_repository.dart';

const String _envSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _envSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const String _envSupabaseBucket = String.fromEnvironment(
  'SUPABASE_BUCKET',
  defaultValue: 'fotos',
);

class SupabaseStorageRepository implements StorageRepository {
  SupabaseStorageRepository({
    String? projectUrl,
    String? apiKey,
    String? bucket,
    http.Client? client,
  })  : projectUrl = _normalizeProjectUrl(projectUrl ?? _envSupabaseUrl),
        apiKey = (apiKey ?? _envSupabaseAnonKey).trim(),
        bucket = _normalizeBucket(bucket ?? _envSupabaseBucket),
        _client = client ?? http.Client();

  final String projectUrl;
  final String apiKey;
  final String bucket;
  final http.Client _client;

  static String _normalizeProjectUrl(String rawUrl) {
    var normalized = rawUrl.trim();
    if (normalized.endsWith('/rest/v1/')) {
      normalized =
          normalized.substring(0, normalized.length - '/rest/v1/'.length);
    } else if (normalized.endsWith('/rest/v1')) {
      normalized =
          normalized.substring(0, normalized.length - '/rest/v1'.length);
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  static String _normalizeBucket(String rawBucket) {
    final trimmed = rawBucket.trim();
    return trimmed.isEmpty ? 'fotos' : trimmed;
  }

  @override
  bool get isConfigured => projectUrl.isNotEmpty && apiKey.isNotEmpty;

  @override
  Future<String> uploadImagem({
    required Uint8List bytes,
    required String caminhoArquivo,
    String contentType = 'image/jpeg',
  }) async {
    if (!isConfigured) {
      throw const StorageException(
        'Não foi possível enviar a foto no momento. Tente novamente.',
      );
    }

    final cleanPath = caminhoArquivo.startsWith('/')
        ? caminhoArquivo.substring(1)
        : caminhoArquivo;
    final uri = Uri.parse('$projectUrl/storage/v1/object/$bucket/$cleanPath');

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'apikey': apiKey,
              'Authorization': 'Bearer $apiKey',
              'Content-Type': contentType,
              'x-upsert': 'true',
            },
            body: bytes,
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return '$projectUrl/storage/v1/object/public/$bucket/$cleanPath'
            '?t=${DateTime.now().millisecondsSinceEpoch}';
      }

      throw const StorageException(
        'Não foi possível enviar a foto no momento. Tente novamente.',
      );
    } on StorageException {
      rethrow;
    } on TimeoutException {
      throw const StorageException(
        'Não foi possível enviar a foto no momento. Tente novamente.',
      );
    } on http.ClientException {
      throw const StorageException(
        'Não foi possível enviar a foto no momento. Tente novamente.',
      );
    } catch (_) {
      throw const StorageException(
        'Não foi possível enviar a foto no momento. Tente novamente.',
      );
    }
  }

  void dispose() {
    _client.close();
  }
}
