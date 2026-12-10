class Edizione {
  const Edizione({
    required this.anno,
    required this.descrizione,
    required this.corrente,
  });

  final int anno;
  final String descrizione;
  final bool corrente;

  factory Edizione.fromMap(Map<String, dynamic> map) {
    return Edizione(
      anno: (map['anno'] as num).toInt(),
      descrizione: map['descrizione'] as String,
      corrente: map['corrente'] as bool? ?? false,
    );
  }
}
