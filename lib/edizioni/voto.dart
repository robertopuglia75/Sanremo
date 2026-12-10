class Voto {
  const Voto({
    required this.id,
    required this.partecipanteId,
    required this.anno,
    required this.utenteId,
    required this.valore,
  });

  final int id;
  final int partecipanteId;
  final int anno;
  final String utenteId;
  final double valore;

  factory Voto.fromMap(Map<String, dynamic> map) {
    return Voto(
      id: (map['id'] as num).toInt(),
      partecipanteId: (map['partecipante_id'] as num).toInt(),
      anno: (map['anno'] as num).toInt(),
      utenteId: map['utente_id'] as String,
      valore: numeroVoto(map['voto']),
    );
  }
}

double numeroVoto(Object? valore) {
  if (valore is num) return valore.toDouble();
  return double.parse(valore.toString());
}

/// Accetta 7, 7.5 e 7,5. Fuori da 0–10 non vale. Il resto si avvicina al mezzo voto.
double? leggiVoto(String testo) {
  final pulito = testo.trim().replaceAll(',', '.');
  if (pulito.isEmpty) return null;
  final valore = double.tryParse(pulito);
  if (valore == null || valore < 0 || valore > 10) return null;
  return (valore * 2).roundToDouble() / 2;
}

/// Il voto successivo, a passi di mezzo. Fuori scala resta dov'è.
double? votoSuccessivo(double? attuale, int direzione) {
  if (direzione == 0) return attuale;
  if (attuale == null) return direzione > 0 ? 0 : null;
  final prossimo = attuale + direzione * 0.5;
  if (prossimo < 0 || prossimo > 10) return attuale;
  return prossimo;
}

String formatoVoto(double valore) {
  final fissato = (valore * 2).roundToDouble() / 2;
  if (fissato == fissato.roundToDouble()) return fissato.toInt().toString();
  return fissato.toStringAsFixed(1).replaceAll('.', ',');
}

String? idVideoYoutube(String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) return null;
  final host = uri.host.toLowerCase();
  if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
    return _id(uri.pathSegments.isEmpty ? null : uri.pathSegments.first);
  }
  if (host == 'youtube.com' || host.endsWith('.youtube.com')) {
    final diretto = uri.queryParameters['v'];
    if (diretto != null) return _id(diretto);
    final pezzi = uri.pathSegments;
    for (final nome in ['embed', 'shorts', 'live']) {
      final indice = pezzi.indexOf(nome);
      if (indice >= 0 && indice + 1 < pezzi.length) return _id(pezzi[indice + 1]);
    }
  }
  return null;
}

String? _id(String? valore) {
  if (valore == null) return null;
  final id = valore.trim();
  if (id.length < 6) return null;
  return id;
}
