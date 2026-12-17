import 'package:flutter_test/flutter_test.dart';
import 'package:prouni_dsi/models/banner_item.dart';

void main() {
  group('BannerItem — Serialização e Inferência de Ação', () {
    test('infere acao "simulador" a partir do nome do arquivo', () {
      final item = BannerItem.fromStorageObject(
        {'id': 'b-2', 'name': '02_simulador.png'},
        'https://example.supabase.co/storage/v1/object/public/fotos/banners/02_simulador.png',
      );

      expect(item.id, 'b-2');
      expect(item.nomeArquivo, '02_simulador.png');
      expect(
        item.imagemUrl,
        'https://example.supabase.co/storage/v1/object/public/fotos/banners/02_simulador.png',
      );
      expect(item.acao, 'simulador');
    });

    test('infere acao "mapa" a partir do nome do arquivo (case-insensitive)', () {
      final item = BannerItem.fromStorageObject(
        {'id': 'b-3', 'name': '03_MAPA_Brasil.PNG'},
        'https://example.supabase.co/storage/v1/object/public/fotos/banners/03_MAPA_Brasil.PNG',
      );

      expect(item.id, 'b-3');
      expect(item.nomeArquivo, '03_MAPA_Brasil.PNG');
      expect(item.acao, 'mapa');
    });

    test('infere acao "info" quando nome nao contem simulador nem mapa', () {
      final item = BannerItem.fromStorageObject(
        {'id': 'b-1', 'name': '01_prouni.png'},
        'https://example.supabase.co/storage/v1/object/public/fotos/banners/01_prouni.png',
      );

      expect(item.acao, 'info');
    });

    test('usa name como fallback quando id esta ausente ou vazio', () {
      final semId = BannerItem.fromStorageObject(
        {'name': '01_prouni.png'},
        'https://example.com/01_prouni.png',
      );
      final idVazio = BannerItem.fromStorageObject(
        {'id': '   ', 'name': '02_simulador.png'},
        'https://example.com/02_simulador.png',
      );

      expect(semId.id, '01_prouni.png');
      expect(idVazio.id, '02_simulador.png');
    });

    test('toMap retorna todos os campos corretamente', () {
      const item = BannerItem(
        id: 'b-10',
        nomeArquivo: '02_simulador.png',
        imagemUrl: 'https://example.com/02_simulador.png',
        acao: 'simulador',
      );

      expect(item.toMap(), {
        'id': 'b-10',
        'nomeArquivo': '02_simulador.png',
        'imagemUrl': 'https://example.com/02_simulador.png',
        'acao': 'simulador',
      });
    });
  });
}
