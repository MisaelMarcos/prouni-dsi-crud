class OpcaoCurso {
  const OpcaoCurso({
    this.id,
    required this.ordemOpcao,
    required this.nomeCurso,
    required this.nomeIes,
    required this.turno,
    required this.modalidade,
    required this.tipoBolsa,
  });

  static const List<String> turnosDisponiveis = [
    'Noturno',
    'Matutino',
    'Vespertino',
    'Integral',
    'A Distancia',
  ];

  static const List<String> modalidadesDisponiveis = [
    'PRESENCIAL',
    'EAD',
  ];

  static const List<String> tiposBolsaDisponiveis = [
    'BOLSA INTEGRAL',
    'BOLSA PARCIAL 50%',
  ];

  final String? id;
  final int ordemOpcao;
  final String nomeCurso;
  final String nomeIes;
  final String turno;
  final String modalidade;
  final String tipoBolsa;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'ordemOpcao': ordemOpcao,
      'nomeCurso': nomeCurso,
      'nomeIes': nomeIes,
      'turno': turno,
      'modalidade': modalidade,
      'tipoBolsa': tipoBolsa,
    };
  }

  factory OpcaoCurso.fromMap(Map<String, dynamic> map, {String? id}) {
    return OpcaoCurso(
      id: id ?? map['id'] as String?,
      ordemOpcao: (map['ordemOpcao'] as num?)?.toInt() ?? 1,
      nomeCurso: map['nomeCurso'] as String? ?? '',
      nomeIes: map['nomeIes'] as String? ?? '',
      turno: map['turno'] as String? ?? 'Noturno',
      modalidade: map['modalidade'] as String? ?? 'PRESENCIAL',
      tipoBolsa: map['tipoBolsa'] as String? ?? 'BOLSA INTEGRAL',
    );
  }

  OpcaoCurso copyWith({
    String? id,
    int? ordemOpcao,
    String? nomeCurso,
    String? nomeIes,
    String? turno,
    String? modalidade,
    String? tipoBolsa,
  }) {
    return OpcaoCurso(
      id: id ?? this.id,
      ordemOpcao: ordemOpcao ?? this.ordemOpcao,
      nomeCurso: nomeCurso ?? this.nomeCurso,
      nomeIes: nomeIes ?? this.nomeIes,
      turno: turno ?? this.turno,
      modalidade: modalidade ?? this.modalidade,
      tipoBolsa: tipoBolsa ?? this.tipoBolsa,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OpcaoCurso &&
        other.id == id &&
        other.ordemOpcao == ordemOpcao &&
        other.nomeCurso == nomeCurso &&
        other.nomeIes == nomeIes &&
        other.turno == turno &&
        other.modalidade == modalidade &&
        other.tipoBolsa == tipoBolsa;
  }

  @override
  int get hashCode => Object.hash(
        id,
        ordemOpcao,
        nomeCurso,
        nomeIes,
        turno,
        modalidade,
        tipoBolsa,
      );
}
