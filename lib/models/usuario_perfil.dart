class UsuarioPerfil {
  UsuarioPerfil({
    required this.uid,
    required this.nome,
    required this.email,
    this.uf,
    this.fotoUrl,
    DateTime? criadoEm,
  }) : criadoEm = criadoEm ?? DateTime.now();

  final String uid;
  final String nome;
  final String email;
  final String? uf;
  final String? fotoUrl;
  final DateTime criadoEm;

  String get primeiroNome {
    final trimmed = nome.trim();
    if (trimmed.isEmpty) return 'Usuário';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get iniciais {
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) {
      final emailTrim = email.trim();
      return emailTrim.isNotEmpty ? emailTrim[0].toUpperCase() : 'U';
    }
    if (partes.length == 1) {
      return partes.first[0].toUpperCase();
    }
    return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'nome': nome,
      'email': email,
      'uf': uf,
      'fotoUrl': fotoUrl,
      'criadoEm': criadoEm.toUtc().toIso8601String(),
    };
  }

  factory UsuarioPerfil.fromMap(
    Map<String, dynamic> map, {
    required String uid,
  }) {
    final rawCriadoEm = map['criadoEm'];
    DateTime parsedCriadoEm;
    if (rawCriadoEm is DateTime) {
      parsedCriadoEm = rawCriadoEm;
    } else if (rawCriadoEm is String) {
      parsedCriadoEm = DateTime.tryParse(rawCriadoEm) ?? DateTime.now();
    } else if (rawCriadoEm is int) {
      parsedCriadoEm = DateTime.fromMillisecondsSinceEpoch(rawCriadoEm);
    } else {
      parsedCriadoEm = DateTime.now();
    }

    final rawUf = map['uf'] as String?;
    final normalizedUf =
        (rawUf != null && rawUf.trim().isNotEmpty) ? rawUf.trim() : null;
    final rawFotoUrl = map['fotoUrl'] as String?;
    final normalizedFotoUrl =
        (rawFotoUrl != null && rawFotoUrl.trim().isNotEmpty)
            ? rawFotoUrl.trim()
            : null;

    return UsuarioPerfil(
      uid: uid,
      nome: (map['nome'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim(),
      uf: normalizedUf,
      fotoUrl: normalizedFotoUrl,
      criadoEm: parsedCriadoEm,
    );
  }

  UsuarioPerfil copyWith({
    String? uid,
    String? nome,
    String? email,
    String? uf,
    bool clearUf = false,
    String? fotoUrl,
    bool clearFotoUrl = false,
    DateTime? criadoEm,
  }) {
    return UsuarioPerfil(
      uid: uid ?? this.uid,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      uf: clearUf ? null : (uf ?? this.uf),
      fotoUrl: clearFotoUrl ? null : (fotoUrl ?? this.fotoUrl),
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UsuarioPerfil &&
        other.uid == uid &&
        other.nome == nome &&
        other.email == email &&
        other.uf == uf &&
        other.fotoUrl == fotoUrl &&
        other.criadoEm.toUtc() == criadoEm.toUtc();
  }

  @override
  int get hashCode =>
      Object.hash(uid, nome, email, uf, fotoUrl, criadoEm.toUtc());
}
