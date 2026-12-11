import 'edizione.dart';
import 'ordine_lista.dart';
import 'partecipante.dart';

/// Blocco di un'edizione. Ogni tabella nuova legata all'anno si aggiunge
/// qui e in EdizioniRepository.blocco, e si ricarica con EdizioniRepository.carica.
/// I voti e i commenti stanno dentro ciascun partecipante.
class EdizioneDati {
  const EdizioneDati({required this.edizione, required this.partecipanti});

  final Edizione edizione;
  final List<Partecipante> partecipanti;

  factory EdizioneDati.fromMap(Map<String, dynamic> map) {
    final righe = map['partecipanti'] as List? ?? const [];
    final partecipanti = [
      for (final riga in righe)
        Partecipante.fromMap(Map<String, dynamic>.from(riga as Map)),
    ];
    return EdizioneDati(
      edizione: Edizione.fromMap(map),
      partecipanti: ordinaPartecipanti(partecipanti, OrdineLista.uscita),
    );
  }
}
