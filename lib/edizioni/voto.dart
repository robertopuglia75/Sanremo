class Voto {
  const Voto({
    required this.id,
    required this.partecipanteId,
    required this.anno,
    required this.utenteId,
    required this.valore,
    this.nome,
  });

  final int id;
  final int partecipanteId;
  final int anno;
  final String utenteId;
  final double valore;
  final String? nome;

  factory Voto.fromMap(Map<String, dynamic> map) {
    return Voto(
      id: (map['id'] as num).toInt(),
      partecipanteId: (map['partecipante_id'] as num).toInt(),
      anno: (map['anno'] as num).toInt(),
      utenteId: map['utente_id'] as String,
      valore: numeroVoto(map['voto']),
      nome: _nomeUtente(map['utenti']),
    );
  }

  Voto conNome(String? nome) {
    final pulito = nome?.trim();
    return Voto(
      id: id,
      partecipanteId: partecipanteId,
      anno: anno,
      utenteId: utenteId,
      valore: valore,
      nome: pulito == null || pulito.isEmpty ? this.nome : pulito,
    );
  }
}

String? _nomeUtente(Object? utente) {
  if (utente is! Map) return null;
  final nome = utente['nome'];
  if (nome is! String) return null;
  final pulito = nome.trim();
  if (pulito.isEmpty) return null;
  return pulito;
}

int mezziVoto(double valore) => (valore * 2).round();

/// Dal 6 in su, dal voto più alto al più basso.
List<Voto> chiPiace(List<Voto> voti) {
  final lista = [
    for (final voto in voti)
      if (mezziVoto(voto.valore) >= 12) voto,
  ];
  lista.sort(_dalPiuAlto);
  return lista;
}

/// Dal voto più basso fino a 5,5.
List<Voto> chiNonPiace(List<Voto> voti) {
  final lista = [
    for (final voto in voti)
      if (mezziVoto(voto.valore) <= 11) voto,
  ];
  lista.sort(_dalPiuBasso);
  return lista;
}

/// 0 sul 6, 1 sul 10.
double intensitaPiace(double valore) {
  return ((mezziVoto(valore) - 12) / 8).clamp(0.0, 1.0);
}

/// 0 sul 5,5, 1 sullo 0.
double intensitaNonPiace(double valore) {
  return ((11 - mezziVoto(valore)) / 11).clamp(0.0, 1.0);
}

int _dalPiuAlto(Voto a, Voto b) {
  final perVoto = mezziVoto(b.valore).compareTo(mezziVoto(a.valore));
  if (perVoto != 0) return perVoto;
  return _perNome(a, b);
}

int _dalPiuBasso(Voto a, Voto b) {
  final perVoto = mezziVoto(a.valore).compareTo(mezziVoto(b.valore));
  if (perVoto != 0) return perVoto;
  return _perNome(a, b);
}

int _perNome(Voto a, Voto b) {
  final perNome = (a.nome ?? '').toLowerCase().compareTo(
    (b.nome ?? '').toLowerCase(),
  );
  if (perNome != 0) return perNome;
  return a.utenteId.compareTo(b.utenteId);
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

/// Il voto successivo, a passi di mezzo. Il primo è 0,5: lo 0 cancella il voto.
double? votoSuccessivo(double? attuale, int direzione) {
  if (direzione == 0) return attuale;
  if (attuale == null || mezziVoto(attuale) <= 0) {
    return direzione > 0 ? 0.5 : 0;
  }
  final prossimo = attuale + direzione * 0.5;
  if (prossimo > 10) return attuale;
  if (mezziVoto(prossimo) <= 0) return 0;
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
      if (indice >= 0 && indice + 1 < pezzi.length)
        return _id(pezzi[indice + 1]);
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
