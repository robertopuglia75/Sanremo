import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'partecipante.dart';

enum OrdineLista {
  classifica,
  artista,
  canzone,
  uscita,
  mio;

  static const _chiave = 'ordine_lista';

  String get etichetta => switch (this) {
    classifica => 'Classifica',
    artista => 'Artista',
    canzone => 'Canzone',
    uscita => 'Uscita',
    mio => 'Il mio voto',
  };

  static OrdineLista daNome(String? nome) {
    for (final valore in values) {
      if (valore.name == nome) return valore;
    }
    return classifica;
  }
}

class OrdineListaController extends ChangeNotifier {
  OrdineListaController._();

  static final OrdineListaController instance = OrdineListaController._();

  OrdineLista _ordine = OrdineLista.classifica;

  OrdineLista get ordine => _ordine;

  Future<void> load({bool notify = true}) async {
    final prefs = await SharedPreferences.getInstance();
    _ordine = OrdineLista.daNome(prefs.getString(OrdineLista._chiave));
    if (notify) notifyListeners();
  }

  Future<void> seleziona(OrdineLista valore) async {
    if (valore == _ordine) return;
    _ordine = valore;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(OrdineLista._chiave, valore.name);
  }

  void ripristina() {
    if (_ordine == OrdineLista.classifica) return;
    _ordine = OrdineLista.classifica;
    notifyListeners();
  }
}

/// Posizione in classifica, 1 per la media più alta. A parità si condivide
/// il posto. Senza voti non c'è posizione.
Map<int, int> posizioniClassifica(List<Partecipante> partecipanti) {
  final classificati =
      [
        for (final partecipante in partecipanti)
          if (partecipante.media != null) partecipante,
      ]..sort((a, b) {
        final perMedia = _centesimi(b.media!).compareTo(_centesimi(a.media!));
        if (perMedia != 0) return perMedia;
        return a.autore.toLowerCase().compareTo(b.autore.toLowerCase());
      });
  final posizioni = <int, int>{};
  var posto = 0;
  int? precedente;
  for (var i = 0; i < classificati.length; i++) {
    final media = _centesimi(classificati[i].media!);
    if (precedente == null || media != precedente) {
      posto = i + 1;
      precedente = media;
    }
    posizioni[classificati[i].id] = posto;
  }
  return posizioni;
}

List<Partecipante> ordinaPartecipanti(
  List<Partecipante> partecipanti,
  OrdineLista ordine, {
  String? utenteId,
}) {
  final posizioni = posizioniClassifica(partecipanti);
  final copia = [...partecipanti];
  copia.sort((a, b) => _confronta(a, b, ordine, posizioni, utenteId));
  return copia;
}

int _confronta(
  Partecipante a,
  Partecipante b,
  OrdineLista ordine,
  Map<int, int> posizioni,
  String? utenteId,
) {
  switch (ordine) {
    case OrdineLista.classifica:
      final postoA = posizioni[a.id];
      final postoB = posizioni[b.id];
      if (postoA == null && postoB == null) return _perAutore(a, b);
      if (postoA == null) return 1;
      if (postoB == null) return -1;
      final perPosto = postoA.compareTo(postoB);
      if (perPosto != 0) return perPosto;
      return _perAutore(a, b);
    case OrdineLista.artista:
      final perAutore = _perAutore(a, b);
      if (perAutore != 0) return perAutore;
      return _perTitolo(a, b);
    case OrdineLista.canzone:
      final perTitolo = _perTitolo(a, b);
      if (perTitolo != 0) return perTitolo;
      return _perAutore(a, b);
    case OrdineLista.uscita:
      final ordineA = a.ordine;
      final ordineB = b.ordine;
      if (ordineA == null && ordineB == null) return _perAutore(a, b);
      if (ordineA == null) return 1;
      if (ordineB == null) return -1;
      final perOrdine = ordineA.compareTo(ordineB);
      if (perOrdine != 0) return perOrdine;
      return _perAutore(a, b);
    case OrdineLista.mio:
      final votoA = utenteId == null ? null : a.votoDi(utenteId);
      final votoB = utenteId == null ? null : b.votoDi(utenteId);
      if (votoA == null && votoB == null) return _perAutore(a, b);
      if (votoA == null) return 1;
      if (votoB == null) return -1;
      final perVoto = _centesimi(votoB).compareTo(_centesimi(votoA));
      if (perVoto != 0) return perVoto;
      return _perAutore(a, b);
  }
}

int _perAutore(Partecipante a, Partecipante b) {
  return a.autore.toLowerCase().compareTo(b.autore.toLowerCase());
}

int _perTitolo(Partecipante a, Partecipante b) {
  return a.titolo.toLowerCase().compareTo(b.titolo.toLowerCase());
}

int _centesimi(double valore) => (valore * 100).round();
