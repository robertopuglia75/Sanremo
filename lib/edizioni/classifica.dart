import 'partecipante.dart';
import 'voto.dart';

/// Media senza il voto più alto e il più basso.
/// Con meno di tre voti non c'è un eccesso da togliere, e resta la media intera.
double? mediaPonderata(Iterable<double> voti) {
  final lista = voti.toList();
  if (lista.isEmpty) return null;
  if (lista.length < 3) {
    return lista.reduce((a, b) => a + b) / lista.length;
  }
  lista.sort();
  final centro = lista.sublist(1, lista.length - 1);
  return centro.reduce((a, b) => a + b) / centro.length;
}

/// Un decimale se non cade su un mezzo punto, altrimenti come i voti.
String formatoPunteggio(double valore) {
  final decimi = (valore * 10).round() / 10;
  final mezzi = (decimi * 2).roundToDouble() / 2;
  if ((decimi - mezzi).abs() < 0.001) return formatoVoto(decimi);
  return decimi.toStringAsFixed(1).replaceAll('.', ',');
}

class VoceClassifica {
  const VoceClassifica({
    required this.partecipante,
    required this.posto,
    required this.punteggio,
  });

  final Partecipante partecipante;
  final int? posto;
  final double? punteggio;
}

/// Dal punteggio più alto. A parità si condivide il posto.
/// Chi non ha un punteggio sta in fondo, senza posto.
List<VoceClassifica> vociClassifica(
  List<Partecipante> partecipanti,
  double? Function(Partecipante partecipante) punteggio,
) {
  final con = <Partecipante>[];
  final senza = <Partecipante>[];
  for (final partecipante in partecipanti) {
    if (punteggio(partecipante) == null) {
      senza.add(partecipante);
    } else {
      con.add(partecipante);
    }
  }
  con.sort((a, b) {
    final diff = _centesimi(punteggio(b)!).compareTo(_centesimi(punteggio(a)!));
    if (diff != 0) return diff;
    return a.autore.toLowerCase().compareTo(b.autore.toLowerCase());
  });
  senza.sort(
    (a, b) => a.autore.toLowerCase().compareTo(b.autore.toLowerCase()),
  );
  final voci = <VoceClassifica>[];
  var posto = 0;
  int? precedente;
  for (var i = 0; i < con.length; i++) {
    final centesimi = _centesimi(punteggio(con[i])!);
    if (precedente == null || centesimi != precedente) {
      posto = i + 1;
      precedente = centesimi;
    }
    voci.add(
      VoceClassifica(
        partecipante: con[i],
        posto: posto,
        punteggio: punteggio(con[i]),
      ),
    );
  }
  for (final partecipante in senza) {
    voci.add(
      VoceClassifica(partecipante: partecipante, posto: null, punteggio: null),
    );
  }
  return voci;
}

class Giudice {
  const Giudice({required this.id, required this.nome});

  final String id;
  final String nome;
}

/// Chi ha votato in questa edizione. L'utente in pagina, se c'è, sta per primo.
List<Giudice> giudiciEdizione(
  List<Partecipante> partecipanti, {
  String? utenteId,
  String? nomeUtente,
}) {
  final nomi = <String, String>{};
  for (final partecipante in partecipanti) {
    for (final voto in partecipante.voti) {
      final nome = voto.nome?.trim();
      final attuale = nomi[voto.utenteId];
      if (attuale == null || attuale == '—') {
        nomi[voto.utenteId] = (nome == null || nome.isEmpty) ? '—' : nome;
      }
    }
  }
  if (utenteId != null && !nomi.containsKey(utenteId)) {
    final nome = nomeUtente?.trim();
    nomi[utenteId] = (nome == null || nome.isEmpty) ? 'Tu' : nome;
  }
  final lista = [
    for (final voce in nomi.entries) Giudice(id: voce.key, nome: voce.value),
  ];
  lista.sort((a, b) {
    if (a.id == utenteId) return -1;
    if (b.id == utenteId) return 1;
    return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
  });
  return lista;
}

int _centesimi(double valore) => (valore * 100).round();
