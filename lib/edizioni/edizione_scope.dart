import 'package:flutter/material.dart';

import 'edizione.dart';
import 'edizione_dati.dart';
import 'edizioni_repository.dart';
import 'commento.dart';
import 'partecipante.dart';
import 'voto.dart';

class EdizioneController extends ChangeNotifier {
  List<Edizione> edizioni = const [];
  Edizione? selezionata;
  EdizioneDati? dati;
  bool loading = true;
  bool caricamentoDati = false;
  String? errore;
  String? erroreDati;

  Future<EdizioneDati> Function(int anno)? leggiDati;

  bool get soloLettura => selezionata != null && !selezionata!.corrente;

  int _richiesta = 0;
  int _aggiornamento = 0;
  bool _vuolePredefinita = false;

  void imposta(List<Edizione> elenco) {
    final ordinate = [...elenco]..sort((a, b) => b.anno.compareTo(a.anno));
    edizioni = ordinate;
    if (!_vuolePredefinita) {
      selezionata = _stessa(elenco) ?? _predefinita() ?? _prima();
    }
    loading = false;
    errore = null;
    notifyListeners();
    if (_vuolePredefinita) apriPredefinita();
  }

  void fallita() {
    loading = false;
    errore = 'Non riesco a leggere le edizioni.';
    notifyListeners();
    if (_vuolePredefinita) apriPredefinita();
  }

  /// All'ingresso si apre l'edizione corrente e si carica il suo blocco.
  Future<void> apriPredefinita() {
    if (loading) {
      _vuolePredefinita = true;
      return Future.value();
    }
    _vuolePredefinita = false;
    final edizione = _predefinita();
    if (edizione == null) {
      dati = null;
      caricamentoDati = false;
      erroreDati = errore ?? 'Non c\'è un\'edizione.';
      notifyListeners();
      return Future.value();
    }
    return carica(edizione);
  }

  void sostituisciPartecipanti(List<Partecipante> partecipanti) {
    final attuali = dati;
    if (attuali == null) return;
    dati = EdizioneDati(edizione: attuali.edizione, partecipanti: partecipanti);
    notifyListeners();
  }

  void togliVoto(int partecipanteId, String utenteId) {
    final attuali = dati;
    if (attuali == null) return;
    dati = EdizioneDati(
      edizione: attuali.edizione,
      partecipanti: [
        for (final partecipante in attuali.partecipanti)
          if (partecipante.id == partecipanteId)
            partecipante.senzaVoto(utenteId)
          else
            partecipante,
      ],
    );
    notifyListeners();
  }

  void impostaVoto(Voto voto) {
    final attuali = dati;
    if (attuali == null) return;
    dati = EdizioneDati(
      edizione: attuali.edizione,
      partecipanti: [
        for (final partecipante in attuali.partecipanti)
          if (partecipante.id == voto.partecipanteId)
            partecipante.conVoto(voto)
          else
            partecipante,
      ],
    );
    notifyListeners();
  }

  void impostaCommento(Commento commento) {
    final attuali = dati;
    if (attuali == null) return;
    dati = EdizioneDati(
      edizione: attuali.edizione,
      partecipanti: [
        for (final partecipante in attuali.partecipanti)
          if (partecipante.id == commento.partecipanteId)
            partecipante.conCommento(commento)
          else
            partecipante,
      ],
    );
    notifyListeners();
  }

  /// Rilegge il blocco già in pagina, senza spinner e senza svuotarlo.
  /// `true` se i dati nuovi sono in pagina, `false` se la lettura fallisce,
  /// `null` se non c'era niente da aggiornare.
  Future<bool?> aggiorna() async {
    final edizione = selezionata;
    final leggi = leggiDati;
    final richiesta = _richiesta;
    if (edizione == null || leggi == null || caricamentoDati || dati == null) {
      return null;
    }
    final token = ++_aggiornamento;
    try {
      final blocco = await leggi(edizione.anno);
      if (!_ancoraValido(token, richiesta, edizione.anno)) return null;
      if (blocco.edizione.anno != edizione.anno) return null;
      dati = blocco;
      selezionata = blocco.edizione;
      erroreDati = null;
      notifyListeners();
      return true;
    } catch (_) {
      if (!_ancoraValido(token, richiesta, edizione.anno)) return null;
      return false;
    }
  }

  bool _ancoraValido(int token, int richiesta, int anno) {
    return token == _aggiornamento &&
        richiesta == _richiesta &&
        selezionata?.anno == anno;
  }

  /// Sostituisce per intero i dati dell'edizione precedente.
  Future<void> carica(Edizione edizione) async {
    final richiesta = ++_richiesta;
    selezionata = edizione;
    dati = null;
    caricamentoDati = true;
    erroreDati = null;
    notifyListeners();
    final leggi = leggiDati;
    if (leggi == null) {
      erroreDati = 'Non riesco a leggere i dati dell\'edizione.';
      caricamentoDati = false;
      notifyListeners();
      return;
    }
    try {
      final blocco = await leggi(edizione.anno);
      if (richiesta != _richiesta) return;
      if (blocco.edizione.anno != edizione.anno) return;
      dati = blocco;
      selezionata = blocco.edizione;
      caricamentoDati = false;
      notifyListeners();
    } catch (_) {
      if (richiesta != _richiesta) return;
      dati = null;
      caricamentoDati = false;
      erroreDati = 'Non riesco a leggere i dati dell\'edizione.';
      notifyListeners();
    }
  }

  Edizione? _stessa(List<Edizione> elenco) {
    final anno = selezionata?.anno;
    if (anno == null) return null;
    for (final edizione in elenco) {
      if (edizione.anno == anno) return edizione;
    }
    return null;
  }

  Edizione? _predefinita() {
    for (final edizione in edizioni) {
      if (edizione.corrente) return edizione;
    }
    return _prima();
  }

  Edizione? _prima() => edizioni.isEmpty ? null : edizioni.first;
}

class EdizioneScope extends StatefulWidget {
  const EdizioneScope({
    super.key,
    required this.child,
    this.loadEdizioni,
    this.loadDati,
  });

  final Widget child;
  final Future<List<Edizione>> Function()? loadEdizioni;
  final Future<EdizioneDati> Function(int anno)? loadDati;

  static EdizioneController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_EdizioneInherited>()
        ?.controller;
  }

  @override
  State<EdizioneScope> createState() => _EdizioneScopeState();
}

class _EdizioneInherited extends InheritedNotifier<EdizioneController> {
  const _EdizioneInherited({
    required EdizioneController controller,
    required super.child,
  }) : super(notifier: controller);

  EdizioneController get controller => notifier!;
}

class _EdizioneScopeState extends State<EdizioneScope> {
  late final EdizioneController _controller = EdizioneController();

  @override
  void initState() {
    super.initState();
    _controller.leggiDati = _leggiDati;
    _carica();
  }

  @override
  void didUpdateWidget(EdizioneScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.leggiDati = _leggiDati;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<EdizioneDati> _leggiDati(int anno) {
    final loadDati = widget.loadDati;
    if (loadDati != null) return loadDati(anno);
    return EdizioniRepository().carica(anno);
  }

  Future<void> _carica() async {
    try {
      final elenco = widget.loadEdizioni != null
          ? await widget.loadEdizioni!()
          : await EdizioniRepository().elenco();
      if (!mounted) return;
      _controller.imposta(elenco);
    } catch (_) {
      if (!mounted) return;
      _controller.fallita();
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EdizioneInherited(controller: _controller, child: widget.child);
  }
}
