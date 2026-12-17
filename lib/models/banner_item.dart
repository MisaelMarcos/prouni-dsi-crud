class BannerItem {
  const BannerItem({
    required this.id,
    required this.nomeArquivo,
    required this.imagemUrl,
    required this.acao,
  });

  final String id;
  final String nomeArquivo;
  final String imagemUrl;
  final String acao;

  factory BannerItem.fromStorageObject(
    Map<String, dynamic> json,
    String publicUrl,
  ) {
    final name = json['name']?.toString() ?? '';
    final rawId = json['id']?.toString().trim();
    final id = (rawId != null && rawId.isNotEmpty) ? rawId : name;
    final lowerName = name.toLowerCase();
    final acao = lowerName.contains('simulador')
        ? 'simulador'
        : lowerName.contains('mapa')
            ? 'mapa'
            : 'info';

    return BannerItem(
      id: id,
      nomeArquivo: name,
      imagemUrl: publicUrl,
      acao: acao,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nomeArquivo': nomeArquivo,
      'imagemUrl': imagemUrl,
      'acao': acao,
    };
  }
}
