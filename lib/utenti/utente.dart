class Utente {
  const Utente({
    required this.id,
    required this.nome,
    required this.immaginePath,
    required this.amministratore,
  });

  final String id;
  final String nome;
  final String? immaginePath;
  final bool amministratore;

  factory Utente.fromMap(Map<String, dynamic> map) {
    return Utente(
      id: map['id'] as String,
      nome: map['nome'] as String,
      immaginePath: map['immagine_path'] as String?,
      amministratore: map['amministratore'] as bool? ?? false,
    );
  }

  Utente copyWith({String? nome, String? immaginePath, bool clearImmagine = false}) {
    return Utente(
      id: id,
      nome: nome ?? this.nome,
      immaginePath: clearImmagine ? null : (immaginePath ?? this.immaginePath),
      amministratore: amministratore,
    );
  }
}
