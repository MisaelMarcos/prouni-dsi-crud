import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/banner_item.dart';
import 'storage_repository.dart';

// Chaves publicas de cliente (pre-configuradas para facilitar a avaliacao academica;
// podem ser sobrescritas via --dart-define em tempo de build).
const String _rawSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _rawSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const String _rawSupabaseBucket = String.fromEnvironment('SUPABASE_BUCKET');

const String _envSupabaseUrl = _rawSupabaseUrl != ''
    ? _rawSupabaseUrl
    : 'https://ulctzqqdpnvznynigsyv.supabase.co';
const String _envSupabaseAnonKey = _rawSupabaseAnonKey != ''
    ? _rawSupabaseAnonKey
    : 'sb_publishable_NseSTTjBdgtLRrBtWtc3AA_PnzLkVT-';
const String _envSupabaseBucket =
    _rawSupabaseBucket != '' ? _rawSupabaseBucket : 'fotos';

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

  static ({String contentType, String extension}) _detectarFormatoImagem(
    Uint8List bytes,
    String fallbackContentType,
  ) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return (contentType: 'image/png', extension: '.png');
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return (contentType: 'image/jpeg', extension: '.jpg');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return (contentType: 'image/webp', extension: '.webp');
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      return (contentType: 'image/gif', extension: '.gif');
    }
    final lower = fallbackContentType.toLowerCase();
    if (lower.contains('png')) {
      return (contentType: 'image/png', extension: '.png');
    }
    if (lower.contains('webp')) {
      return (contentType: 'image/webp', extension: '.webp');
    }
    return (contentType: 'image/jpeg', extension: '.jpg');
  }

  static String _ajustarExtensao(String path, String novaExtensao) {
    final clean = path.startsWith('/') ? path.substring(1) : path;
    final lastDot = clean.lastIndexOf('.');
    final lastSlash = clean.lastIndexOf('/');
    if (lastDot > lastSlash) {
      return '${clean.substring(0, lastDot)}$novaExtensao';
    }
    return '$clean$novaExtensao';
  }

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

    final formato = _detectarFormatoImagem(bytes, contentType);
    final cleanPath = _ajustarExtensao(caminhoArquivo, formato.extension);
    final uri = Uri.parse('$projectUrl/storage/v1/object/$bucket/$cleanPath');

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'apikey': apiKey,
              'Authorization': 'Bearer $apiKey',
              'Content-Type': formato.contentType,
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

  @override
  Future<List<BannerItem>> listarBanners({String pasta = 'banners'}) async {
    if (!isConfigured) {
      return const <BannerItem>[];
    }

    final cleanPasta = pasta.trim().replaceAll(RegExp(r'^/+|/+$'), '');
    final uri = Uri.parse('$projectUrl/storage/v1/object/list/$bucket');

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'apikey': apiKey,
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'prefix': cleanPasta,
              'limit': 20,
              'offset': 0,
              'sortBy': {'column': 'name', 'order': 'asc'},
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const <BannerItem>[];
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List<dynamic>) {
        return const <BannerItem>[];
      }

      final banners = <BannerItem>[];
      for (final entry in decoded) {
        if (entry is! Map) continue;
        final item = Map<String, dynamic>.from(entry);
        final name = item['name'];
        if (name is! String) continue;

        final trimmedName = name.trim();
        if (trimmedName.isEmpty || trimmedName.startsWith('.')) continue;

        final lower = trimmedName.toLowerCase();
        final isImage = lower.endsWith('.png') ||
            lower.endsWith('.jpg') ||
            lower.endsWith('.jpeg') ||
            lower.endsWith('.webp');
        if (!isImage) continue;

        final objectPath =
            cleanPasta.isEmpty ? trimmedName : '$cleanPasta/$trimmedName';
        final publicUrl =
            '$projectUrl/storage/v1/object/public/$bucket/$objectPath';
        banners.add(BannerItem.fromStorageObject(item, publicUrl));
      }

      return banners;
    } catch (_) {
      return const <BannerItem>[];
    }
  }

  void dispose() {
    _client.close();
  }
}
