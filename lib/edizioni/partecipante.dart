class Partecipante {
  const Partecipante({
    required this.id,
    required this.anno,
    required this.nome,
    this.cognome,
    required this.titolo,
    this.testo,
    this.url,
    this.ordine,
    this.immaginePath,
  });

  final int id;
  final int anno;
  final String nome;
  final String? cognome;
  final String titolo;
  final String? testo;
  final String? url;
  final int? ordine;
  final String? immaginePath;

  /// Nome e cognome, come vanno letti sulla card.
  String get autore {
    final secondo = cognome?.trim();
    if (secondo == null || secondo.isEmpty) return nome;
    return '$nome $secondo';
  }

  Partecipante conOrdine(int valore) {
    return Partecipante(
      id: id,
      anno: anno,
      nome: nome,
      cognome: cognome,
      titolo: titolo,
      testo: testo,
      url: url,
      ordine: valore,
      immaginePath: immaginePath,
    );
  }

  factory Partecipante.fromMap(Map<String, dynamic> map) {
    return Partecipante(
      id: (map['id'] as num).toInt(),
      anno: (map['anno'] as num).toInt(),
      nome: map['nome'] as String,
      cognome: map['cognome'] as String?,
      titolo: map['titolo'] as String,
      testo: map['testo'] as String?,
      url: map['url'] as String?,
      ordine: (map['ordine'] as num?)?.toInt(),
      immaginePath: map['immagine_path'] as String?,
    );
  }
}

/// Sposta un cantante e riassegna l'ordine da 1 a N.
List<Partecipante> spostaPartecipanti(
  List<Partecipante> lista,
  int da,
  int a,
) {
  if (da == a || da < 0 || a < 0 || da >= lista.length || a >= lista.length) {
    return lista;
  }
  final prossima = [...lista];
  final spostato = prossima.removeAt(da);
  prossima.insert(a, spostato);
  return [
    for (var i = 0; i < prossima.length; i++) prossima[i].conOrdine(i + 1),
  ];
}
