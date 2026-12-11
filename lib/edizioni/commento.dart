class Commento {
  const Commento({
    required this.id,
    required this.partecipanteId,
    required this.anno,
    required this.utenteId,
    required this.testo,
    required this.creatoIl,
    this.nome,
    this.immaginePath,
  });

  final int id;
  final int partecipanteId;
  final int anno;
  final String utenteId;
  final String testo;
  final DateTime creatoIl;
  final String? nome;
  final String? immaginePath;

  factory Commento.fromMap(Map<String, dynamic> map) {
    final utente = map['utenti'];
    String? nome;
    String? immagine;
    if (utente is Map) {
      final letto = utente['nome'];
      if (letto is String && letto.trim().isNotEmpty) nome = letto.trim();
      final path = utente['immagine_path'];
      if (path is String && path.trim().isNotEmpty) immagine = path.trim();
    }
    return Commento(
      id: (map['id'] as num).toInt(),
      partecipanteId: (map['partecipante_id'] as num).toInt(),
      anno: (map['anno'] as num).toInt(),
      utenteId: map['utente_id'] as String,
      testo: map['testo'] as String,
      creatoIl: DateTime.parse(map['creato_il'] as String),
      nome: nome,
      immaginePath: immagine,
    );
  }
}

/// Dal più vecchio al più nuovo. A parità di orario, per id.
List<Commento> commentiInOrdine(List<Commento> commenti) {
  final lista = [...commenti];
  lista.sort((a, b) {
    final perTempo = a.creatoIl.compareTo(b.creatoIl);
    if (perTempo != 0) return perTempo;
    return a.id.compareTo(b.id);
  });
  return lista;
}
