import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'card_size_controller.dart';
import 'card_size_layout.dart';
import 'card_size_slider.dart';
import 'edizioni/ascolto_edizione.dart';
import 'edizioni/edizione.dart';
import 'edizioni/edizione_scope.dart';
import 'edizioni/grafici_pagina.dart';
import 'edizioni/edizioni_repository.dart';
import 'edizioni/ordine_lista.dart';
import 'edizioni/partecipante.dart';
import 'edizioni/voto.dart';
import 'edizioni/partecipante_pagina.dart';
import 'edizioni/partecipante_scheda.dart';
import 'sessione_locale.dart';
import 'utenti/utente.dart';
import 'utenti/utenti_repository.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<({String url, String anonKey})> _loadSupabaseConfig() async {
  if (_supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty) {
    return (url: _supabaseUrl, anonKey: _supabaseAnonKey);
  }

  await dotenv.load(fileName: '.env');
  final url = dotenv.env['SUPABASE_URL'];
  final anonKey = dotenv.env['SUPABASE_ANON_KEY'];
  if (url == null || anonKey == null || url.isEmpty || anonKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL e SUPABASE_ANON_KEY mancanti. '
      'In locale usa .env; in produzione passa --dart-define.',
    );
  }
  return (url: url, anonKey: anonKey);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await _loadSupabaseConfig();
  await Supabase.initialize(url: config.url, publishableKey: config.anonKey);
  await CardSizeController.instance.load(notify: false);
  await OrdineListaController.instance.load(notify: false);
  runApp(const SanremoApp());
}

class SanremoApp extends StatelessWidget {
  const SanremoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sanremo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B3A6B)),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      builder: (context, child) =>
          EdizioneScope(child: child ?? const SizedBox.shrink()),
      navigatorObservers: [_osservatoreRotte],
      home: const SanremoHomePage(),
    );
  }
}

final _osservatoreRotte = RouteObserver<ModalRoute<void>>();

const _bannerAsset = 'assets/branding/banner_strip.png';
const _headerHeight = 80.0;

class SanremoHomePage extends StatefulWidget {
  const SanremoHomePage({super.key, this.loadUtenti, this.ascolto});

  final Future<List<Utente>> Function()? loadUtenti;

  /// Se manca, la lista ascolta i cambiamenti su Supabase.
  final AscoltoEdizione? ascolto;

  @override
  State<SanremoHomePage> createState() => _SanremoHomePageState();
}

class _SanremoHomePageState extends State<SanremoHomePage> {
  UtentiRepository? _repository;
  List<Utente>? _utenti;
  bool _loading = true;
  String? _error;
  bool _avvio = true;

  UtentiRepository get _repo => _repository ??= UtentiRepository();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final utentiFuture = widget.loadUtenti != null
          ? widget.loadUtenti!()
          : _repo.elenco();
      final idFuture = _avvio
          ? SessioneLocale.leggi()
          : Future<String?>.value();
      final utenti = await utentiFuture;
      final id = await idFuture;
      if (!mounted) return;
      final ricordato = _avvio ? _trova(utenti, id) : null;
      if (_avvio && id != null && ricordato == null) {
        await SessioneLocale.dimentica();
      }
      _avvio = false;
      if (!mounted) return;
      setState(() {
        _utenti = utenti;
        _loading = false;
      });
      if (ricordato != null) await _entra(ricordato);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Non riesco a leggere gli utenti.';
        _loading = false;
      });
    }
  }

  Future<void> _creaUtente() async {
    final dati = await showDialog<_NuovoUtenteDati>(
      context: context,
      builder: (context) => const _NuovoUtenteDialog(),
    );
    if (!mounted || dati == null) return;
    try {
      await _repo.crea(
        nome: dati.nome,
        bytes: dati.bytes,
        contentType: dati.contentType,
      );
      if (!mounted) return;
      await _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a creare l\'utente.')),
      );
    }
  }

  Utente? _trova(List<Utente> utenti, String? id) {
    if (id == null) return null;
    for (final utente in utenti) {
      if (utente.id == id) return utente;
    }
    return null;
  }

  Future<void> _entra(Utente utente) async {
    await SessioneLocale.ricordi(utente.id);
    if (!mounted) return;
    EdizioneScope.maybeOf(context)?.apriPredefinita();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            _SessionePage(utente: utente, ascolto: widget.ascolto),
      ),
    );
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const _SanremoAppBar(),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: _reload, child: const Text('Riprova')),
          ],
        ),
      );
    }
    final utenti = _utenti ?? const <Utente>[];
    return GridView.builder(
      padding: const EdgeInsets.all(24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisExtent: 230,
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
      ),
      itemCount: utenti.length + (widget.loadUtenti == null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == utenti.length) {
          return _NuovoUtenteButton(onTap: _creaUtente);
        }
        final utente = utenti[index];
        return _UtenteButton(
          nome: utente.nome,
          imageUrl: utente.immaginePath == null ? null : _repo.urlDi(utente),
          amministratore: utente.amministratore,
          onTap: () => _entra(utente),
        );
      },
    );
  }
}

class _SessionePage extends StatefulWidget {
  const _SessionePage({required this.utente, required this.ascolto});

  final Utente utente;
  final AscoltoEdizione? ascolto;

  @override
  State<_SessionePage> createState() => _SessionePageState();
}

enum _Schermata { votazioni, grafici }

class _SessionePageState extends State<_SessionePage> {
  UtentiRepository? _repository;
  final _picker = ImagePicker();
  late Utente _utente;
  bool _saving = false;
  var _schermata = _Schermata.votazioni;

  UtentiRepository get _repo => _repository ??= UtentiRepository();

  @override
  void initState() {
    super.initState();
    _utente = widget.utente;
  }

  void _goBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sei già sulla pagina iniziale')),
    );
  }

  Future<void> _changeName() async {
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(initialName: _utente.nome),
    );
    if (!mounted || saved == null || saved == _utente.nome) return;
    await _runSave(() async {
      final updated = await _repo.aggiornaNome(_utente, saved);
      if (!mounted) return;
      setState(() => _utente = updated);
    });
  }

  Future<void> _changeImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _ImageSourceSheet(),
    );
    if (!mounted || source == null) return;
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (!mounted || file == null) return;
    final bytes = await file.readAsBytes();
    final contentType = _contentType(file);
    if (contentType != 'image/jpeg' &&
        contentType != 'image/png' &&
        contentType != 'image/webp') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usa una foto JPG, PNG o WebP.')),
      );
      return;
    }
    await _runSave(() async {
      final updated = await _repo.salvaImmagine(
        utente: _utente,
        bytes: bytes,
        contentType: contentType,
      );
      if (!mounted) return;
      setState(() => _utente = updated);
    });
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Esci'),
        content: const Text('Torni alla schermata di scelta.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Esci'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await SessioneLocale.dimentica();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _runSave(Future<void> Function() action) async {
    setState(() => _saving = true);
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a salvare il profilo.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _utente.immaginePath == null ? null : _repo.urlDi(_utente);
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: _NavigationDrawer(
        onBack: _goBack,
        schermata: _schermata,
        onVotazioni: () => setState(() => _schermata = _Schermata.votazioni),
        onGrafici: () => setState(() => _schermata = _Schermata.grafici),
      ),
      endDrawer: _ProfileDrawer(
        name: _utente.nome,
        imageUrl: imageUrl,
        onChangeName: _changeName,
        onChangeImage: _changeImage,
        onSignOut: _signOut,
      ),
      appBar: _SanremoAppBar(
        actions: [
          Builder(
            builder: (context) => _ProfileButton(
              imageUrl: imageUrl,
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator())
          : _schermata == _Schermata.grafici
          ? _AscoltoVivo(
              ascolto: widget.ascolto,
              child: GraficiPagina(
                utenteId: _utente.id,
                nomeUtente: _utente.nome,
              ),
            )
          : _DatiEdizione(
              amministratore: _utente.amministratore,
              utenteId: _utente.id,
              ascolto: widget.ascolto,
            ),
    );
  }
}

class _DatiEdizione extends StatefulWidget {
  const _DatiEdizione({
    required this.amministratore,
    required this.utenteId,
    required this.ascolto,
  });

  final bool amministratore;
  final String utenteId;
  final AscoltoEdizione? ascolto;

  @override
  State<_DatiEdizione> createState() => _DatiEdizioneState();
}

class _DatiEdizioneState extends State<_DatiEdizione>
    with CardSizeSliderMixin, WidgetsBindingObserver, RouteAware {
  static const _attesaCambiamento = Duration(milliseconds: 400);

  late final AscoltoEdizione _ascolto =
      widget.ascolto ?? AscoltoEdizione.supabase();
  EdizioneController? _controller;
  Timer? _attesa;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prossimo = EdizioneScope.maybeOf(context);
    if (!identical(prossimo, _controller)) {
      _controller?.removeListener(_sullaEdizione);
      _controller = prossimo;
      _controller?.addListener(_sullaEdizione);
    }
    final route = ModalRoute.of(context);
    if (route is ModalRoute<void>) {
      _osservatoreRotte.subscribe(this, route);
    }
    _allineaAscolto();
  }

  @override
  void dispose() {
    _attesa?.cancel();
    _ascolto.chiudi();
    _controller?.removeListener(_sullaEdizione);
    _osservatoreRotte.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    disposeCardSizeSliderMixin();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _allineaAscolto();
      _controller?.aggiorna();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _ascolto.chiudi();
    }
  }

  @override
  void didPush() => _allineaAscolto();

  @override
  void didPopNext() {
    _allineaAscolto();
    _controller?.aggiorna();
  }

  @override
  void didPop() => _ascolto.chiudi();

  void _sullaEdizione() => _allineaAscolto();

  bool get _paginaVisibile {
    if (!mounted) return false;
    final stato = WidgetsBinding.instance.lifecycleState;
    return stato == null || stato == AppLifecycleState.resumed;
  }

  void _allineaAscolto() {
    if (!mounted || !_paginaVisibile) {
      _ascolto.chiudi();
      return;
    }
    final anno = _controller?.dati?.edizione.anno;
    if (anno == null) {
      _ascolto.chiudi();
      return;
    }
    _ascolto.ascolta(anno, _programmaAggiornamento);
  }

  void _programmaAggiornamento() {
    _attesa?.cancel();
    _attesa = Timer(_attesaCambiamento, () {
      if (!mounted || !_paginaVisibile) return;
      _controller?.aggiorna();
    });
  }

  Future<void> _aggiornaOra() async {
    final controller = EdizioneScope.maybeOf(context);
    if (controller == null) return;
    final ok = await controller.aggiorna();
    if (!mounted || ok != false) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Non riesco ad aggiornare.')));
  }

  bool _puoGestire(EdizioneController controller) {
    return widget.amministratore && !controller.soloLettura;
  }

  void _apri(Partecipante partecipante) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PartecipantePagina(
          partecipanteId: partecipante.id,
          utenteId: widget.utenteId,
        ),
      ),
    );
  }

  Future<void> _aggiungi() async {
    final modifica = await mostraSchedaPartecipante(context);
    if (!mounted || modifica == null) return;
    final controller = EdizioneScope.maybeOf(context);
    final edizione = controller?.selezionata;
    final dati = controller?.dati;
    if (controller == null || edizione == null || dati == null) return;
    try {
      await EdizioniRepository().inserisci(
        anno: edizione.anno,
        nome: modifica.nome,
        cognome: modifica.cognome,
        titolo: modifica.titolo,
        testo: modifica.testo,
        url: modifica.url,
        foto: modifica.foto,
        contentType: modifica.contentType,
        idsPrima: [
          for (final partecipante in dati.partecipanti) partecipante.id,
        ],
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a creare il partecipante.')),
      );
    }
    if (!mounted) return;
    await controller.carica(edizione);
  }

  Future<void> _modifica(Partecipante partecipante) async {
    final modifica = await mostraSchedaPartecipante(context, partecipante);
    if (!mounted || modifica == null) return;
    final controller = EdizioneScope.maybeOf(context);
    final edizione = controller?.selezionata;
    if (controller == null || edizione == null) return;
    try {
      await EdizioniRepository().aggiorna(
        partecipante: partecipante,
        nome: modifica.nome,
        cognome: modifica.cognome,
        titolo: modifica.titolo,
        testo: modifica.testo,
        url: modifica.url,
        foto: modifica.foto,
        contentType: modifica.contentType,
      );
      if (!mounted) return;
      await controller.carica(edizione);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a salvare il partecipante.')),
      );
    }
  }

  Future<void> _elimina(Partecipante partecipante) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Elimina'),
        content: Text('Eliminare ${partecipante.autore} da questa edizione?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (!mounted || conferma != true) return;
    final controller = EdizioneScope.maybeOf(context);
    final edizione = controller?.selezionata;
    if (controller == null || edizione == null) return;
    try {
      await EdizioniRepository().elimina(partecipante);
      if (!mounted) return;
      await controller.carica(edizione);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Non riesco a eliminare il partecipante.'),
        ),
      );
    }
  }

  Future<void> _riordina(List<Partecipante> lista, int da, int a) async {
    final controller = EdizioneScope.maybeOf(context);
    final edizione = controller?.dati?.edizione;
    if (controller == null || edizione == null) return;
    final nuova = spostaPartecipanti(lista, da, a);
    if (identical(nuova, lista)) return;
    controller.sostituisciPartecipanti(nuova);
    try {
      await EdizioniRepository().riordina(edizione.anno, [
        for (final partecipante in nuova) partecipante.id,
      ]);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a salvare l\'ordine.')),
      );
      await controller.carica(edizione);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = EdizioneScope.maybeOf(context);
    if (controller == null || controller.caricamentoDati) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.erroreDati != null) {
      final edizione = controller.selezionata;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(controller.erroreDati!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: edizione == null
                  ? controller.apriPredefinita
                  : () => controller.carica(edizione),
              child: const Text('Riprova'),
            ),
          ],
        ),
      );
    }
    final dati = controller.dati;
    if (dati == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final partecipanti = dati.partecipanti;
    final gestisce = _puoGestire(controller);
    return Stack(
      children: [
        Positioned.fill(
          child: ListenableBuilder(
            listenable: Listenable.merge([
              CardSizeController.instance,
              OrdineListaController.instance,
            ]),
            builder: (context, _) {
              final ordine = OrdineListaController.instance.ordine;
              final mostrati = ordinaPartecipanti(
                partecipanti,
                ordine,
                utenteId: widget.utenteId,
              );
              final posizioni = posizioniClassifica(partecipanti);
              if (mostrati.isEmpty) {
                return const Center(child: Text('Nessun partecipante.'));
              }
              return _griglia(
                mostrati,
                posizioni,
                gestisce: gestisce,
                puoSpostare: ordine == OrdineLista.uscita,
              );
            },
          ),
        ),
        GridFabBar(
          sizeSliderOpen: sizeSliderOpen,
          onToggleSizeSlider: toggleCardSizeSlider,
          onSliderInteraction: bumpCardSizeSliderAutoClose,
          onAggiorna: _aggiornaOra,
          onAggiungi: gestisce ? _aggiungi : null,
        ),
      ],
    );
  }

  Widget _griglia(
    List<Partecipante> mostrati,
    Map<int, int> posizioni, {
    required bool gestisce,
    required bool puoSpostare,
  }) {
    return ListenableBuilder(
      listenable: CardSizeController.instance,
      builder: (context, _) {
        final contentWidth = GridFabBar.contentWidth(context);
        final columns = CardSizeLayout.crossAxisCountForScale(
          contentWidth,
          CardSizeController.instance.scale,
        );
        final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
        return SlidableAutoCloseBehavior(
          child: GridView.builder(
            padding: EdgeInsets.fromLTRB(20, 18, 40, 96 + bottomInset),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: CardSizeLayout.spacing,
              crossAxisSpacing: CardSizeLayout.spacing,
              childAspectRatio: _PosterPartecipante.aspectRatio,
            ),
            itemCount: mostrati.length,
            itemBuilder: (context, index) {
              final partecipante = mostrati[index];
              final poster = _PosterPartecipante(
                partecipante: partecipante,
                onTap: () => _apri(partecipante),
              );
              final scheda = gestisce
                  ? _CellaGestita(
                      index: index,
                      partecipante: partecipante,
                      trascina: puoSpostare,
                      onModifica: () => _modifica(partecipante),
                      onElimina: () => _elimina(partecipante),
                      onSposta: (da, a) => _riordina(mostrati, da, a),
                      child: poster,
                    )
                  : poster;
              return _SegniClassifica(
                posizione: posizioni[partecipante.id],
                media: partecipante.media,
                mio: partecipante.votoDi(widget.utenteId),
                child: scheda,
              );
            },
          ),
        );
      },
    );
  }
}

class _SegniClassifica extends StatelessWidget {
  const _SegniClassifica({
    required this.posizione,
    required this.media,
    required this.mio,
    required this.child,
  });

  final int? posizione;
  final double? media;
  final double? mio;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scala = (constraints.maxWidth / 200).clamp(0.7, 1.2);
        final sponLato = 6.0 * scala;
        final sponAlto = 10.0 * scala;
        final latoMedia = 46.0 * scala;
        final latoMio = 32.0 * scala;
        final sfioro = 3.0 * scala;
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            child,
            if (posizione != null)
              Positioned(
                right: -22 * scala,
                bottom: -12 * scala,
                child: IgnorePointer(child: _StellaPosto(posizione!, scala)),
              ),
            Positioned(
              right: -sponLato,
              top: -sponAlto,
              child: IgnorePointer(
                child: SizedBox(
                  width: latoMedia,
                  height: latoMedia + latoMio - sfioro,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _TondoVoto(
                        valore: media,
                        lato: latoMedia,
                        font: 32 * scala,
                        bordo: const Color(0xFF1F8A4C),
                        testo: const Color(0xFF1F8A4C),
                        etichetta: media == null
                            ? 'Media non disponibile'
                            : 'Media ${formatoVoto(media!)}',
                      ),
                      Positioned(
                        top: latoMedia - sfioro,
                        right: -8 * scala,
                        child: _TondoVoto(
                          valore: mio,
                          lato: latoMio,
                          font: 15 * scala,
                          bordo: const Color(0xFFE4C36A),
                          testo: const Color(0xFF1B3A6B),
                          etichetta: mio == null
                              ? 'Il tuo voto non c\'è'
                              : 'Il tuo voto ${formatoVoto(mio!)}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StellaPosto extends StatelessWidget {
  const _StellaPosto(this.posizione, this.scala);

  final int posizione;
  final double scala;

  @override
  Widget build(BuildContext context) {
    final lato = 66.0 * scala;
    return Semantics(
      label: 'Posizione $posizione',
      child: SizedBox(
        width: lato,
        height: lato,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.star_rounded,
              size: lato,
              color: const Color(0xFFE4C36A),
              shadows: const [
                Shadow(
                  color: Color(0x66000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            SizedBox(
              width: lato * 0.34,
              height: lato * 0.30,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$posizione',
                  style: TextStyle(
                    color: const Color(0xFF1B3A6B),
                    fontWeight: FontWeight.w800,
                    fontSize: lato * 0.30,
                    height: 1,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TondoVoto extends StatelessWidget {
  const _TondoVoto({
    required this.valore,
    required this.lato,
    required this.font,
    required this.bordo,
    required this.testo,
    required this.etichetta,
  });

  final double? valore;
  final double lato;
  final double font;
  final Color bordo;
  final Color testo;
  final String etichetta;

  @override
  Widget build(BuildContext context) {
    final vuoto = valore == null;
    return Semantics(
      label: etichetta,
      child: Container(
        width: lato,
        height: lato,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(
            color: vuoto ? const Color(0xFFD5D8DE) : bordo,
            width: 3,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40101820),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: lato * 0.08),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              vuoto ? '—' : formatoVoto(valore!),
              style: TextStyle(
                color: vuoto ? const Color(0xFFC5CAD3) : testo,
                fontWeight: FontWeight.w800,
                fontSize: font,
                height: 1,
                letterSpacing: -0.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Col dito si tiene premuto. Col mouse quella pressione non parte:
/// Flutter la annulla se il puntatore si sposta di un pixel, e lo swipe
/// di Modifica se lo prende prima. Sopra la card il mouse trascina subito.
class _TrascinabileMouse extends Draggable<int> {
  const _TrascinabileMouse({
    required super.child,
    required super.feedback,
    super.data,
    super.childWhenDragging,
    super.dragAnchorStrategy,
  });

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) {
    return _RiconoscitoreMouse()..onStart = onStart;
  }
}

class _RiconoscitoreMouse extends ImmediateMultiDragGestureRecognizer {
  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) {
    return _PuntatoreMouse(event.position, event.kind, gestureSettings);
  }

  @override
  String get debugDescription => 'trascina con il mouse';
}

class _PuntatoreMouse extends MultiDragPointerState {
  _PuntatoreMouse(super.initialPosition, super.kind, super.gestureSettings);

  static const _soglia = 8.0;

  @override
  void checkForResolutionAfterMove() {
    if (pendingDelta!.distance > _soglia) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    starter(initialPosition);
  }
}

class _CellaGestita extends StatefulWidget {
  const _CellaGestita({
    required this.index,
    required this.partecipante,
    required this.onModifica,
    required this.onElimina,
    required this.trascina,
    required this.onSposta,
    required this.child,
  });

  final int index;
  final Partecipante partecipante;
  final bool trascina;
  final VoidCallback onModifica;
  final VoidCallback onElimina;
  final void Function(int da, int a) onSposta;
  final Widget child;

  @override
  State<_CellaGestita> createState() => _CellaGestitaState();
}

class _CellaGestitaState extends State<_CellaGestita> {
  var _mouse = false;

  void _entra(PointerEnterEvent _) {
    if (!_mouse) setState(() => _mouse = true);
  }

  @override
  Widget build(BuildContext context) {
    final scheda = _schedaSlidable(enabled: !(_mouse && widget.trascina));
    if (!widget.trascina) return scheda;
    return MouseRegion(
      onEnter: _entra,
      child: DragTarget<int>(
        onWillAcceptWithDetails: (details) => details.data != widget.index,
        onAcceptWithDetails: (details) =>
            widget.onSposta(details.data, widget.index),
        builder: (context, candidate, rejected) {
          final contenuto = DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: candidate.isEmpty
                  ? null
                  : Border.all(color: const Color(0xFFE4C36A), width: 3),
            ),
            child: scheda,
          );
          final feedback = Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 160,
              height: 160 / _PosterPartecipante.aspectRatio,
              child: _PosterPartecipante(partecipante: widget.partecipante),
            ),
          );
          final vuoto = DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x141B3A6B),
              borderRadius: BorderRadius.circular(28),
            ),
          );
          if (_mouse) {
            return _TrascinabileMouse(
              data: widget.index,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: feedback,
              childWhenDragging: vuoto,
              child: contenuto,
            );
          }
          return LongPressDraggable<int>(
            data: widget.index,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: feedback,
            childWhenDragging: vuoto,
            child: contenuto,
          );
        },
      ),
    );
  }

  Widget _schedaSlidable({required bool enabled}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Slidable(
        key: ValueKey('slidable-${widget.partecipante.id}'),
        enabled: enabled,
        groupTag: 'partecipanti',
        startActionPane: ActionPane(
          motion: const BehindMotion(),
          extentRatio: 0.46,
          children: [
            CustomSlidableAction(
              onPressed: (_) => widget.onModifica(),
              backgroundColor: const Color(0xFFF5C400),
              foregroundColor: const Color(0xFF1B3A6B),
              child: const _AzioneSwipe(
                icon: Icons.edit_outlined,
                label: 'Modifica',
              ),
            ),
          ],
        ),
        endActionPane: ActionPane(
          motion: const BehindMotion(),
          extentRatio: 0.46,
          children: [
            CustomSlidableAction(
              onPressed: (_) => widget.onElimina(),
              backgroundColor: const Color(0xFFD32F2F),
              foregroundColor: Colors.white,
              child: const _AzioneSwipe(
                icon: Icons.delete_outline,
                label: 'Elimina',
              ),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

class _AzioneSwipe extends StatelessWidget {
  const _AzioneSwipe({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 26),
        const SizedBox(height: 6),
        Text(
          label,
          softWrap: false,
          maxLines: 1,
          overflow: TextOverflow.fade,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _PosterPartecipante extends StatelessWidget {
  const _PosterPartecipante({required this.partecipante, this.onTap});

  final Partecipante partecipante;
  final VoidCallback? onTap;

  /// Larghezza / altezza, come una copertina.
  static const aspectRatio = 1 / 1.38;

  @override
  Widget build(BuildContext context) {
    final path = partecipante.immaginePath;
    final url = (path == null || path.isEmpty)
        ? null
        : EdizioniRepository().urlFoto(path);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: LayoutBuilder(
        key: ValueKey('poster-${partecipante.id}'),
        builder: (context, constraints) {
          final scale = (constraints.maxWidth / 360).clamp(0.42, 1.2);
          return _poster(url, scale);
        },
      ),
    );
  }

  Widget _poster(String? url, double scale) {
    final pad = 22 * scale;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x331B3A6B),
            blurRadius: 28,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF12284A)),
            if (url != null)
              Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              )
            else
              Center(
                child: Icon(
                  Icons.person_outline,
                  color: Colors.white24,
                  size: 72 * scale,
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0xCC07111F),
                    Color(0xF207111F),
                  ],
                  stops: [0, 0.42, 0.72, 1],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(pad, pad, pad, pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 36 * scale,
                    height: 3,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE4C36A),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  SizedBox(height: 12 * scale),
                  Text(
                    partecipante.titolo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32 * scale,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 8 * scale),
                  Text(
                    partecipante.autore,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: const Color(0xFFE7D7A8),
                      fontSize: 18 * scale,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiene aperto l'ascolto dei voti mentre si guardano i grafici.
class _AscoltoVivo extends StatefulWidget {
  const _AscoltoVivo({required this.ascolto, required this.child});

  final AscoltoEdizione? ascolto;
  final Widget child;

  @override
  State<_AscoltoVivo> createState() => _AscoltoVivoState();
}

class _AscoltoVivoState extends State<_AscoltoVivo>
    with WidgetsBindingObserver, RouteAware {
  static const _attesaCambiamento = Duration(milliseconds: 400);

  late final AscoltoEdizione _ascolto =
      widget.ascolto ?? AscoltoEdizione.supabase();
  EdizioneController? _controller;
  Timer? _attesa;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prossimo = EdizioneScope.maybeOf(context);
    if (!identical(prossimo, _controller)) {
      _controller?.removeListener(_sullaEdizione);
      _controller = prossimo;
      _controller?.addListener(_sullaEdizione);
    }
    final route = ModalRoute.of(context);
    if (route is ModalRoute<void>) {
      _osservatoreRotte.subscribe(this, route);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _allineaAscolto();
    });
  }

  @override
  void dispose() {
    _attesa?.cancel();
    _ascolto.chiudi();
    _controller?.removeListener(_sullaEdizione);
    _osservatoreRotte.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _allineaAscolto();
      _controller?.aggiorna();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _ascolto.chiudi();
    }
  }

  @override
  void didPush() => _allineaAscolto();

  @override
  void didPopNext() {
    _allineaAscolto();
    _controller?.aggiorna();
  }

  @override
  void didPop() => _ascolto.chiudi();

  void _sullaEdizione() => _allineaAscolto();

  bool get _paginaVisibile {
    if (!mounted) return false;
    final stato = WidgetsBinding.instance.lifecycleState;
    return stato == null || stato == AppLifecycleState.resumed;
  }

  void _allineaAscolto() {
    if (!mounted || !_paginaVisibile) {
      _ascolto.chiudi();
      return;
    }
    final anno = _controller?.dati?.edizione.anno;
    if (anno == null) {
      _ascolto.chiudi();
      return;
    }
    _ascolto.ascolta(anno, _programmaAggiornamento);
  }

  void _programmaAggiornamento() {
    _attesa?.cancel();
    _attesa = Timer(_attesaCambiamento, () {
      if (!mounted || !_paginaVisibile) return;
      _controller?.aggiorna();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _NavigationDrawer extends StatelessWidget {
  const _NavigationDrawer({
    required this.onBack,
    required this.schermata,
    required this.onVotazioni,
    required this.onGrafici,
  });

  final VoidCallback onBack;
  final _Schermata schermata;
  final VoidCallback onVotazioni;
  final VoidCallback onGrafici;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _DrawerBanner(),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _DrawerAction(
                    icon: Icons.arrow_back_rounded,
                    label: 'Indietro',
                    onTap: () {
                      Navigator.pop(context);
                      onBack();
                    },
                  ),
                  _DrawerAction(
                    icon: Icons.how_to_vote_outlined,
                    label: 'Votazioni',
                    selezionata: schermata == _Schermata.votazioni,
                    onTap: () {
                      Navigator.pop(context);
                      onVotazioni();
                    },
                  ),
                  _DrawerAction(
                    icon: Icons.bar_chart_rounded,
                    label: 'Grafici',
                    selezionata: schermata == _Schermata.grafici,
                    onTap: () {
                      Navigator.pop(context);
                      onGrafici();
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            _EdizioniBlock(onScelta: onVotazioni),
          ],
        ),
      ),
    );
  }
}

class _EdizioniBlock extends StatelessWidget {
  const _EdizioniBlock({required this.onScelta});

  final VoidCallback onScelta;

  @override
  Widget build(BuildContext context) {
    final controller = EdizioneScope.maybeOf(context);
    if (controller == null) return const SizedBox.shrink();

    if (controller.loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.errore != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(controller.errore!),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
      child: _ListaEdizioni(
        edizioni: controller.edizioni,
        selezionata: controller.selezionata?.anno,
        onTap: (edizione) {
          controller.carica(edizione);
          Navigator.pop(context);
          onScelta();
        },
      ),
    );
  }
}

class _ListaEdizioni extends StatelessWidget {
  const _ListaEdizioni({
    required this.edizioni,
    required this.selezionata,
    required this.onTap,
  });

  final List<Edizione> edizioni;
  final int? selezionata;
  final ValueChanged<Edizione> onTap;

  static const _righeVisibili = 3;
  static const _altezzaRiga = 36.0;

  @override
  Widget build(BuildContext context) {
    final lista = ListView.builder(
      key: const Key('edizioni-lista'),
      shrinkWrap: true,
      primary: false,
      physics: edizioni.length > _righeVisibili
          ? const ClampingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      itemCount: edizioni.length,
      itemBuilder: (context, index) {
        final edizione = edizioni[index];
        return _EdizioneTile(
          edizione: edizione,
          selezionata: selezionata == edizione.anno,
          onTap: () => onTap(edizione),
        );
      },
    );
    if (edizioni.length <= _righeVisibili) return lista;
    return SizedBox(height: _righeVisibili * _altezzaRiga, child: lista);
  }
}

class _EdizioneTile extends StatelessWidget {
  const _EdizioneTile({
    required this.edizione,
    required this.selezionata,
    required this.onTap,
  });

  final Edizione edizione;
  final bool selezionata;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final corrente = edizione.corrente;
    final colore = corrente ? scheme.primary : scheme.onSurface;
    return Material(
      color: corrente
          ? scheme.primary.withValues(alpha: 0.12)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: selezionata
                ? Border.all(color: scheme.primary, width: 1.5)
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  edizione.descrizione,
                  style: TextStyle(color: colore, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(
                corrente
                    ? Icons.check_circle_rounded
                    : Icons.visibility_outlined,
                color: corrente ? scheme.primary : scheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileDrawer extends StatelessWidget {
  const _ProfileDrawer({
    required this.name,
    required this.imageUrl,
    required this.onChangeName,
    required this.onChangeImage,
    required this.onSignOut,
  });

  final String name;
  final String? imageUrl;
  final VoidCallback onChangeName;
  final VoidCallback onChangeImage;
  final VoidCallback onSignOut;

  void _closeThen(BuildContext context, VoidCallback action) {
    Navigator.pop(context);
    action();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: Column(
                children: [
                  _UtenteAvatar(imageUrl: imageUrl, radius: 36),
                  const SizedBox(height: 12),
                  Text(name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Profilo',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _DrawerAction(
              icon: Icons.badge_outlined,
              label: 'Cambia nome',
              onTap: () => _closeThen(context, onChangeName),
            ),
            _DrawerAction(
              icon: Icons.photo_camera_outlined,
              label: 'Cambia immagine',
              onTap: () => _closeThen(context, onChangeImage),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _DrawerAction(
              icon: Icons.logout_rounded,
              label: 'Esci',
              destructive: true,
              onTap: () => _closeThen(context, onSignOut),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerBanner extends StatelessWidget {
  const _DrawerBanner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Image(
            image: AssetImage(_bannerAsset),
            fit: BoxFit.cover,
            alignment: Alignment.center,
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0x00000000), Colors.white],
                stops: [0, 0.42, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerAction extends StatelessWidget {
  const _DrawerAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.selezionata = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final bool selezionata;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.primary;
    return ListTile(
      selected: selezionata,
      selectedTileColor: scheme.primary.withValues(alpha: 0.12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(label, style: TextStyle(color: destructive ? color : null)),
      onTap: onTap,
    );
  }
}

class _NuovoUtenteDati {
  const _NuovoUtenteDati({
    required this.nome,
    required this.bytes,
    required this.contentType,
  });

  final String nome;
  final Uint8List bytes;
  final String contentType;
}

class _NuovoUtenteDialog extends StatefulWidget {
  const _NuovoUtenteDialog();

  @override
  State<_NuovoUtenteDialog> createState() => _NuovoUtenteDialogState();
}

class _NuovoUtenteDialogState extends State<_NuovoUtenteDialog> {
  final _nome = TextEditingController();
  final _picker = ImagePicker();
  Uint8List? _bytes;
  String? _tipoFoto;
  String? _erroreNome;
  bool _sceltaInCorso = false;

  bool get _pronto =>
      _nome.text.trim().isNotEmpty && _bytes != null && !_sceltaInCorso;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _scegliFoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => const _ImageSourceSheet(),
    );
    if (!mounted || source == null) return;
    setState(() => _sceltaInCorso = true);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (!mounted || file == null) return;
      final bytes = await file.readAsBytes();
      final tipo = _contentType(file);
      if (!mounted) return;
      if (tipo != 'image/jpeg' && tipo != 'image/png' && tipo != 'image/webp') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Usa una foto JPG, PNG o WebP.')),
        );
        return;
      }
      setState(() {
        _bytes = bytes;
        _tipoFoto = tipo;
      });
    } finally {
      if (mounted) setState(() => _sceltaInCorso = false);
    }
  }

  void _crea() {
    final nome = _nome.text.trim();
    if (nome.isEmpty) {
      setState(() => _erroreNome = 'Scrivi un nome');
      return;
    }
    final bytes = _bytes;
    final tipo = _tipoFoto;
    if (bytes == null || tipo == null) return;
    Navigator.pop(
      context,
      _NuovoUtenteDati(nome: nome, bytes: bytes, contentType: tipo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Nuovo utente'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nome,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() => _erroreNome = null),
            onSubmitted: (_) => _crea(),
            decoration: InputDecoration(
              labelText: 'Nome',
              hintText: 'Come vuoi comparire',
              errorText: _erroreNome,
            ),
          ),
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 48,
            backgroundColor: theme.colorScheme.primary,
            backgroundImage: _bytes == null ? null : MemoryImage(_bytes!),
            child: _bytes == null
                ? const Icon(Icons.person, color: Colors.white, size: 48)
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            _bytes == null ? 'Per crearlo serve una foto.' : 'Foto pronta.',
            style: theme.textTheme.bodySmall,
          ),
          TextButton.icon(
            onPressed: _sceltaInCorso ? null : _scegliFoto,
            icon: Icon(
              _bytes == null
                  ? Icons.add_a_photo_outlined
                  : Icons.photo_camera_outlined,
            ),
            label: Text(
              _bytes == null ? 'Scatta o scegli una foto' : 'Cambia foto',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: _pronto ? _crea : null,
          child: const Text('Salva'),
        ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initialName, this.title = 'Cambia nome'});

  final String initialName;
  final String title;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Scrivi un nome');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: 'Nome',
          hintText: 'Come vuoi comparire',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(onPressed: _save, child: const Text('Salva')),
      ],
    );
  }
}

class _SanremoAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _SanremoAppBar({this.actions});

  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(_headerHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: _headerHeight,
      automaticallyImplyLeading: true,
      centerTitle: true,
      titleSpacing: 0,
      title: const _BannerTitle(),
      actions: actions,
    );
  }
}

class _BannerTitle extends StatelessWidget {
  const _BannerTitle();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 2, bottom: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Image(
          image: AssetImage(_bannerAsset),
          height: 72,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class _ProfileButton extends StatelessWidget {
  const _ProfileButton({required this.imageUrl, required this.onPressed});

  final String? imageUrl;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 6),
      child: IconButton(
        tooltip: 'Profilo',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 48),
          fixedSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: _UtenteAvatar(imageUrl: imageUrl, radius: 24),
      ),
    );
  }
}

class _UtenteAvatar extends StatelessWidget {
  const _UtenteAvatar({required this.imageUrl, required this.radius});

  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return CircleAvatar(
      radius: radius,
      backgroundColor: primary,
      backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl!),
      child: imageUrl == null
          ? Icon(Icons.person, color: Colors.white, size: radius)
          : null,
    );
  }
}

class _UtenteButton extends StatelessWidget {
  const _UtenteButton({
    required this.nome,
    required this.imageUrl,
    required this.amministratore,
    required this.onTap,
  });

  final String nome;
  final String? imageUrl;
  final bool amministratore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: const Color(0xFFF7F8FB),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _UtenteAvatar(imageUrl: imageUrl, radius: 52),
              const SizedBox(height: 14),
              Text(
                nome,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              if (amministratore)
                Text(
                  'Amministratore',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NuovoUtenteButton extends StatelessWidget {
  const _NuovoUtenteButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_add_alt_1,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text('Nuovo utente', style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Scatta una foto'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Scegli dalla galleria'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    );
  }
}

String _contentType(XFile file) {
  final mime = file.mimeType;
  if (mime == 'image/jpeg' || mime == 'image/png' || mime == 'image/webp') {
    return mime!;
  }
  final name = file.name.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  return mime ?? 'application/octet-stream';
}
