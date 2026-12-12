import 'commento.dart';
import 'voto.dart';

class Partecipante {
  const Partecipante({
    required this.id,
    required this.anno,
    required this.nome,
    this.cognome,
    required this.titolo,
    this.testo,
    this.storia,
    this.url,
    this.ordine,
    this.immaginePath,
    this.voti = const [],
    this.commenti = const [],
  });

  final int id;
  final int anno;
  final String nome;
  final String? cognome;
  final String titolo;
  final String? testo;
  final String? storia;
  final String? url;
  final int? ordine;
  final String? immaginePath;
  final List<Voto> voti;
  final List<Commento> commenti;

  double? votoDi(String utenteId) {
    for (final voto in voti) {
      if (voto.utenteId == utenteId) return voto.valore;
    }
    return null;
  }

  double? get media {
    if (voti.isEmpty) return null;
    final somma = voti.fold<double>(0, (totale, voto) => totale + voto.valore);
    return somma / voti.length;
  }

  String? _nomeDi(String utenteId) {
    for (final voto in voti) {
      if (voto.utenteId == utenteId) return voto.nome;
    }
    return null;
  }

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
      storia: storia,
      url: url,
      ordine: valore,
      immaginePath: immaginePath,
      voti: voti,
      commenti: commenti,
    );
  }

  Partecipante senzaVoto(String utenteId) {
    return Partecipante(
      id: id,
      anno: anno,
      nome: nome,
      cognome: cognome,
      titolo: titolo,
      testo: testo,
      storia: storia,
      url: url,
      ordine: ordine,
      immaginePath: immaginePath,
      voti: [
        for (final esistente in voti)
          if (esistente.utenteId != utenteId) esistente,
      ],
      commenti: commenti,
    );
  }

  Partecipante conVoto(Voto voto) {
    return Partecipante(
      id: id,
      anno: anno,
      nome: nome,
      cognome: cognome,
      titolo: titolo,
      testo: testo,
      storia: storia,
      url: url,
      ordine: ordine,
      immaginePath: immaginePath,
      voti: [
        for (final esistente in voti)
          if (esistente.utenteId != voto.utenteId) esistente,
        voto.nome == null ? voto.conNome(_nomeDi(voto.utenteId)) : voto,
      ],
      commenti: commenti,
    );
  }

  Partecipante conCommento(Commento commento) {
    return Partecipante(
      id: id,
      anno: anno,
      nome: nome,
      cognome: cognome,
      titolo: titolo,
      testo: testo,
      storia: storia,
      url: url,
      ordine: ordine,
      immaginePath: immaginePath,
      voti: voti,
      commenti: [
        for (final esistente in commenti)
          if (esistente.id != commento.id) esistente,
        commento,
      ],
    );
  }

  factory Partecipante.fromMap(Map<String, dynamic> map) {
    final righe = map['voti'] as List? ?? const [];
    final messaggi = map['commenti'] as List? ?? const [];
    return Partecipante(
      id: (map['id'] as num).toInt(),
      anno: (map['anno'] as num).toInt(),
      nome: map['nome'] as String,
      cognome: map['cognome'] as String?,
      titolo: map['titolo'] as String,
      testo: map['testo'] as String?,
      storia: map['storia'] as String?,
      url: map['url'] as String?,
      ordine: (map['ordine'] as num?)?.toInt(),
      immaginePath: map['immagine_path'] as String?,
      voti: [
        for (final riga in righe)
          Voto.fromMap(Map<String, dynamic>.from(riga as Map)),
      ],
      commenti: [
        for (final riga in messaggi)
          Commento.fromMap(Map<String, dynamic>.from(riga as Map)),
      ],
    );
  }
}

/// Sposta un cantante e riassegna l'ordine da 1 a N.
List<Partecipante> spostaPartecipanti(List<Partecipante> lista, int da, int a) {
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
