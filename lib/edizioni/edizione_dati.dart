import 'edizione.dart';
import 'partecipante.dart';

/// Blocco di un'edizione. Ogni tabella nuova legata all'anno si aggiunge
/// qui e in EdizioniRepository.blocco, e si ricarica con EdizioniRepository.carica.
/// I voti stanno dentro ciascun partecipante.
class EdizioneDati {
  const EdizioneDati({required this.edizione, required this.partecipanti});

  final Edizione edizione;
  final List<Partecipante> partecipanti;

  factory EdizioneDati.fromMap(Map<String, dynamic> map) {
    final righe = map['partecipanti'] as List? ?? const [];
    final partecipanti = [
      for (final riga in righe)
        Partecipante.fromMap(Map<String, dynamic>.from(riga as Map)),
    ]..sort(_confronta);
    return EdizioneDati(
      edizione: Edizione.fromMap(map),
      partecipanti: partecipanti,
    );
  }
}

int _confronta(Partecipante a, Partecipante b) {
  final ordineA = a.ordine;
  final ordineB = b.ordine;
  if (ordineA == null && ordineB == null) return a.nome.compareTo(b.nome);
  if (ordineA == null) return 1;
  if (ordineB == null) return -1;
  final perOrdine = ordineA.compareTo(ordineB);
  if (perOrdine != 0) return perOrdine;
  return a.nome.compareTo(b.nome);
}
