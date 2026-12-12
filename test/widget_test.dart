import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanremo/card_size_controller.dart';
import 'package:sanremo/card_size_layout.dart';
import 'package:sanremo/edizioni/ascolto_edizione.dart';
import 'package:sanremo/edizioni/classifica.dart';
import 'package:sanremo/edizioni/commento.dart';
import 'package:sanremo/edizioni/edizione.dart';
import 'package:sanremo/edizioni/grafici_pagina.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sanremo/edizioni/edizione_dati.dart';
import 'package:sanremo/edizioni/edizione_scope.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:sanremo/edizioni/ordine_lista.dart';
import 'package:sanremo/edizioni/partecipante.dart';
import 'package:sanremo/edizioni/partecipante_pagina.dart';
import 'package:sanremo/edizioni/video_pagina.dart';
import 'package:sanremo/edizioni/voto.dart';
import 'package:sanremo/main.dart';
import 'package:sanremo/sessione_locale.dart';
import 'package:sanremo/utenti/utente.dart';

Future<List<Utente>> _nessunUtente() async => const [];

Future<List<Utente>> _roberto() async => const [
  Utente(id: '1', nome: 'Roberto', immaginePath: null, amministratore: false),
];

Future<List<Edizione>> _dueEdizioni() async => const [
  Edizione(anno: 2027, descrizione: 'Sanremo 2027', corrente: true),
  Edizione(anno: 2026, descrizione: 'Sanremo 2026', corrente: false),
];

Voto _voto(int id, double valore) {
  return Voto(
    id: id,
    partecipanteId: id,
    anno: 2027,
    utenteId: '1',
    valore: valore,
    nome: 'Roberto',
  );
}

EdizioneDati _blocco(int anno, String nome) {
  return EdizioneDati(
    edizione: Edizione(
      anno: anno,
      descrizione: 'Sanremo $anno',
      corrente: anno == 2027,
    ),
    partecipanti: [
      Partecipante(id: anno, anno: anno, nome: nome, titolo: 'Canzone $anno'),
    ],
  );
}

Future<EdizioneDati> _datiVuoti(int anno) async => EdizioneDati(
  edizione: Edizione(
    anno: anno,
    descrizione: 'Sanremo $anno',
    corrente: anno == 2027,
  ),
  partecipanti: const [],
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OrdineListaController.instance.ripristina();
  });

  testWidgets('mostra la schermata di scelta', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _nessunUtente,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(SanremoHomePage), findsOneWidget);
  });

  testWidgets('le edizioni compaiono solo dopo l\'ingresso', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: _datiVuoti,
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byTooltip('Open navigation menu'), findsNothing);

    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    final drawer = find.byType(Drawer);
    expect(
      tester
          .getTopLeft(
            find.descendant(of: drawer, matching: find.text('Indietro')),
          )
          .dy,
      lessThan(
        tester
            .getTopLeft(
              find.descendant(of: drawer, matching: find.text('Sanremo 2027')),
            )
            .dy,
      ),
    );
    expect(
      find.descendant(of: drawer, matching: find.text('Sanremo 2027')),
      findsOneWidget,
    );
    expect(find.text('In corso'), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.text('Sanremo 2026'), findsOneWidget);
    final lista = find.byKey(const Key('edizioni-lista'));
    expect(tester.getSize(lista).height, lessThan(80));
    expect(
      tester.getRect(drawer).bottom - tester.getRect(lista).bottom,
      lessThan(36),
    );
    expect(
      tester.getRect(lista).top,
      greaterThan(
        tester
                .getRect(
                  find.descendant(of: drawer, matching: find.text('Grafici')),
                )
                .bottom +
            24,
      ),
    );
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.tap(find.text('Sanremo 2026'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text('In corso'), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets(
    'votazioni e grafici stanno nel drawer e l\'annata apre le votazioni',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => EdizioneScope(
            loadEdizioni: _dueEdizioni,
            loadDati: (anno) async =>
                _blocco(anno, anno == 2027 ? '883' : 'Ospite 2026'),
            child: child ?? const SizedBox.shrink(),
          ),
          home: SanremoHomePage(
            ascolto: AscoltoEdizione.silenzioso(),
            loadUtenti: _roberto,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Roberto'));
      await tester.pumpAndSettle();

      expect(find.text('Canzone 2027'), findsOneWidget);

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.text('Votazioni'), findsOneWidget);
      expect(find.text('Grafici'), findsOneWidget);

      await tester.tap(find.text('Grafici'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('poster-2027')), findsNothing);
      expect(find.text('Canzone 2027'), findsOneWidget);
      expect(find.text('Grafici'), findsNothing);
      expect(find.text('Classifiche'), findsOneWidget);
      expect(find.text('Sanremo 2027'), findsNothing);

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sanremo 2026'));
      await tester.pumpAndSettle();

      expect(find.text('Grafici'), findsNothing);
      expect(find.text('Ospite 2026'), findsOneWidget);
      expect(find.text('Canzone 2026'), findsOneWidget);
      expect(find.byTooltip('Nuovo partecipante'), findsNothing);
    },
  );

  testWidgets(
    'dalla classifica un nome apre la scheda e indietro torna ai grafici',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => EdizioneScope(
            loadEdizioni: _dueEdizioni,
            loadDati: (anno) async => EdizioneDati(
              edizione: Edizione(
                anno: anno,
                descrizione: 'Sanremo $anno',
                corrente: anno == 2027,
              ),
              partecipanti: [
                Partecipante(
                  id: 1,
                  anno: anno,
                  nome: '883',
                  titolo: 'Come mai',
                  voti: [_voto(1, 9)],
                ),
                Partecipante(
                  id: 2,
                  anno: anno,
                  nome: 'Luca',
                  titolo: 'Altra',
                  voti: [_voto(2, 6)],
                ),
              ],
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          home: SanremoHomePage(
            ascolto: AscoltoEdizione.silenzioso(),
            loadUtenti: _roberto,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Roberto'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Grafici'));
      await tester.pumpAndSettle();

      double fontDi(String titolo) {
        return tester.widget<Text>(find.text(titolo)).style!.fontSize!;
      }

      expect(fontDi('Come mai'), fontDi('Altra'));
      expect(fontDi('9'), greaterThan(22));
      expect(find.text('In testa'), findsNothing);
      final cardDi = (String titolo) => tester.getSize(
        find.ancestor(of: find.text(titolo), matching: find.byType(InkWell)),
      );
      expect(cardDi('Come mai'), cardDi('Altra'));
      final prima = tester.getTopLeft(find.text('Come mai'));
      final seconda = tester.getTopLeft(find.text('Altra'));
      expect(seconda.dx, greaterThan(prima.dx + 80));
      expect((seconda.dy - prima.dy).abs(), lessThan(30));

      await tester.tap(find.text('Come mai'));
      await tester.pumpAndSettle();
      expect(find.text('A chi piace'), findsOneWidget);
      expect(find.byKey(const ValueKey('poster-1')), findsNothing);

      await tester.tap(find.byTooltip('Indietro'));
      await tester.pumpAndSettle();
      expect(find.text('A chi piace'), findsNothing);
      expect(find.text('Generale'), findsOneWidget);
      expect(find.text('Come mai'), findsOneWidget);
      expect(find.byKey(const ValueKey('poster-1')), findsNothing);

      final generale = tester.getTopLeft(find.text('Generale'));
      await tester.tap(find.text('Ponderata'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Generale')), generale);
      expect(find.text('Come mai'), findsOneWidget);
      await tester.tap(find.text('Per utente'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Generale')), generale);
      expect(
        tester.getTopLeft(find.text('Utente')).dy,
        greaterThan(tester.getBottomLeft(find.text('Per utente')).dy),
      );
      expect(find.text('Roberto'), findsWidgets);
      expect(fontDi('Come mai'), fontDi('Altra'));
    },
  );

  testWidgets('sul telefono un nome lungo resta dentro la card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const titolo = 'Una canzone dal titolo lunghissimo che non deve uscire';
    const artista = 'Un cantante dal nome davvero molto lungo';
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: () async => const [
            Edizione(anno: 2027, descrizione: 'Sanremo 2027', corrente: true),
          ],
          loadDati: (anno) async => EdizioneDati(
            edizione: Edizione(
              anno: anno,
              descrizione: 'Sanremo $anno',
              corrente: true,
            ),
            partecipanti: [
              Partecipante(
                id: 1,
                anno: anno,
                nome: artista,
                titolo: titolo,
                voti: [_voto(1, 9.5)],
              ),
              Partecipante(
                id: 2,
                anno: anno,
                nome: 'Luca',
                titolo: 'Corta',
                voti: [_voto(2, 6)],
              ),
            ],
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: const GraficiPagina(utenteId: '1', nomeUtente: 'Roberto'),
      ),
    );
    await tester.pump();
    EdizioneScope.maybeOf(
      tester.element(find.byType(GraficiPagina)),
    )!.apriPredefinita();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final testo = tester.widget<Text>(find.text(titolo));
    expect(testo.maxLines, 2);
    expect(testo.overflow, TextOverflow.ellipsis);
    final nome = tester.widget<Text>(find.textContaining(artista));
    expect(nome.maxLines, 2);
    Size cardDi(String etichetta) {
      return tester.getSize(
        find.ancestor(of: find.text(etichetta), matching: find.byType(InkWell)),
      );
    }

    expect(cardDi(titolo), cardDi('Corta'));
    final prima = tester.getTopLeft(find.text(titolo));
    final seconda = tester.getTopLeft(find.text('Corta'));
    expect(seconda.dy, greaterThan(prima.dy + 40));
    expect((seconda.dx - prima.dx).abs(), lessThan(24));
    expect(
      tester.widget<Text>(find.text('9,5')).style!.fontSize!,
      greaterThan(12),
    );
  });

  testWidgets('molte edizioni scorrono dentro al loro blocco', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: () async => [
            for (var anno = 2027; anno >= 2020; anno--)
              Edizione(
                anno: anno,
                descrizione: 'Sanremo $anno',
                corrente: anno == 2027,
              ),
          ],
          loadDati: _datiVuoti,
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    final lista = find.byKey(const Key('edizioni-lista'));
    expect(tester.getSize(lista).height, greaterThan(100));
    expect(tester.getSize(lista).height, lessThan(120));
    expect(find.text('Indietro'), findsOneWidget);
    expect(find.text('Sanremo 2020'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Sanremo 2020'),
      80,
      scrollable: find.descendant(of: lista, matching: find.byType(Scrollable)),
    );
    expect(find.text('Sanremo 2020'), findsOneWidget);
    expect(find.text('Indietro'), findsOneWidget);
  });

  testWidgets(
    'il login carica l\'edizione corrente e la selezione la sostituisce',
    (tester) async {
      final richieste = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => EdizioneScope(
            loadEdizioni: _dueEdizioni,
            loadDati: (anno) async {
              richieste.add(anno);
              return _blocco(anno, anno == 2027 ? '883' : 'Ospite 2026');
            },
            child: child ?? const SizedBox.shrink(),
          ),
          home: SanremoHomePage(
            ascolto: AscoltoEdizione.silenzioso(),
            loadUtenti: _roberto,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(richieste, isEmpty);

      await tester.tap(find.text('Roberto'));
      await tester.pumpAndSettle();

      expect(richieste, [2027]);
      expect(find.text('883'), findsOneWidget);
      expect(find.text('Canzone 2027'), findsOneWidget);
      expect(find.byTooltip('Nuovo partecipante'), findsNothing);
      expect(find.text('Ospite 2026'), findsNothing);

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sanremo 2026'));
      await tester.pumpAndSettle();

      expect(richieste, [2027, 2026]);
      expect(find.text('Ospite 2026'), findsOneWidget);
      expect(find.text('Canzone 2026'), findsOneWidget);
      expect(find.text('883'), findsNothing);
      expect(find.text('Canzone 2027'), findsNothing);
    },
  );

  test(
    'una risposta vecchia non rimpiazza il blocco appena caricato',
    () async {
      final controller = EdizioneController();
      final attesa2026 = Completer<EdizioneDati>();
      controller.leggiDati = (anno) {
        if (anno == 2026) return attesa2026.future;
        return Future.value(_blocco(anno, '883'));
      };

      const edizione2026 = Edizione(
        anno: 2026,
        descrizione: 'Sanremo 2026',
        corrente: false,
      );
      const edizione2027 = Edizione(
        anno: 2027,
        descrizione: 'Sanremo 2027',
        corrente: true,
      );

      final prima = controller.carica(edizione2026);
      final seconda = controller.carica(edizione2027);
      await seconda;

      expect(controller.dati!.partecipanti.single.nome, '883');

      attesa2026.complete(_blocco(2026, 'Ospite 2026'));
      await prima;

      expect(controller.dati!.edizione.anno, 2027);
      expect(controller.dati!.partecipanti.single.nome, '883');
      controller.dispose();
    },
  );

  test('aggiorna sostituisce il blocco senza svuotare la pagina', () async {
    final controller = EdizioneController();
    const edizione = Edizione(
      anno: 2027,
      descrizione: 'Sanremo 2027',
      corrente: true,
    );
    controller.leggiDati = (anno) async => _blocco(anno, '883');
    await controller.carica(edizione);
    expect(controller.caricamentoDati, isFalse);

    controller.leggiDati = (anno) async => _blocco(anno, 'Nuovo');
    expect(await controller.aggiorna(), isTrue);
    expect(controller.caricamentoDati, isFalse);
    expect(controller.dati!.partecipanti.single.nome, 'Nuovo');

    controller.leggiDati = (anno) async => throw StateError('rete');
    expect(await controller.aggiorna(), isFalse);
    expect(controller.dati!.partecipanti.single.nome, 'Nuovo');
    expect(controller.erroreDati, isNull);
    controller.dispose();
  });

  test(
    'un aggiornamento vecchio non sostituisce l\'edizione appena caricata',
    () async {
      final controller = EdizioneController();
      final attesa = Completer<EdizioneDati>();
      const edizione2027 = Edizione(
        anno: 2027,
        descrizione: 'Sanremo 2027',
        corrente: true,
      );
      const edizione2026 = Edizione(
        anno: 2026,
        descrizione: 'Sanremo 2026',
        corrente: false,
      );
      controller.leggiDati = (anno) async => _blocco(anno, 'Prima');
      await controller.carica(edizione2027);

      controller.leggiDati = (anno) => attesa.future;
      final aggiornamento = controller.aggiorna();
      controller.leggiDati = (anno) async => _blocco(anno, 'Seconda');
      await controller.carica(edizione2026);
      attesa.complete(_blocco(2027, 'Vecchio'));
      expect(await aggiornamento, isNull);

      expect(controller.dati!.edizione.anno, 2026);
      expect(controller.dati!.partecipanti.single.nome, 'Seconda');
      controller.dispose();
    },
  );

  test('sul telefono lo slider va da una card a tre', () {
    const width = 360.0;
    expect(CardSizeLayout.maxColumns(width), 3);
    expect(CardSizeLayout.crossAxisCountForScale(width, 1), 1);
    expect(CardSizeLayout.crossAxisCountForScale(width, 0.5), 2);
    expect(CardSizeLayout.crossAxisCountForScale(width, 0), 3);
  });

  testWidgets('il pulsante apre lo slider e la card si riduce', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await CardSizeController.instance.setScale(1);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => _blocco(anno, '883'),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    final larga = tester
        .getSize(find.byKey(const ValueKey('poster-2027')))
        .width;
    expect(larga, greaterThan(700));

    await tester.tap(find.byTooltip('Dimensione card'));
    await tester.pump();
    expect(find.byType(Slider), findsOneWidget);

    await CardSizeController.instance.setScale(0);
    await tester.pump();

    final stretta = tester
        .getSize(find.byKey(const ValueKey('poster-2027')))
        .width;
    expect(stretta, lessThan(larga / 2));

    await tester.pump(const Duration(seconds: 2));
    await CardSizeController.instance.setScale(CardSizeController.defaultScale);
  });

  test('spostare un cantante ricalcola l\'ordine da 1 a N', () {
    final lista = [
      for (var i = 1; i <= 3; i++)
        Partecipante(
          id: i,
          anno: 2027,
          nome: 'Cantante $i',
          titolo: 'Canzone $i',
          ordine: i,
        ),
    ];
    final mossa = spostaPartecipanti(lista, 0, 2);
    expect(
      [for (final p in mossa) p.nome],
      ['Cantante 2', 'Cantante 3', 'Cantante 1'],
    );
    expect([for (final p in mossa) p.ordine], [1, 2, 3]);
    expect(identical(spostaPartecipanti(lista, 1, 1), lista), isTrue);
  });

  test('la classifica mette in testa la media più alta', () {
    final bianca = Partecipante(
      id: 1,
      anno: 2027,
      nome: 'Bianca',
      titolo: 'Zeta',
      ordine: 2,
      voti: const [
        Voto(id: 1, partecipanteId: 1, anno: 2027, utenteId: '1', valore: 8),
      ],
    );
    final aldo = Partecipante(
      id: 2,
      anno: 2027,
      nome: 'Aldo',
      titolo: 'Alba',
      ordine: 1,
      voti: const [
        Voto(id: 2, partecipanteId: 2, anno: 2027, utenteId: '1', valore: 6),
        Voto(id: 3, partecipanteId: 2, anno: 2027, utenteId: '2', valore: 4),
      ],
    );
    final senza = Partecipante(
      id: 3,
      anno: 2027,
      nome: 'Ciro',
      titolo: 'Notte',
    );
    final pari = Partecipante(
      id: 4,
      anno: 2027,
      nome: 'Dario',
      titolo: 'Onda',
      voti: const [
        Voto(id: 4, partecipanteId: 4, anno: 2027, utenteId: '1', valore: 8),
      ],
    );
    final tutti = [bianca, aldo, senza, pari];
    final posti = posizioniClassifica(tutti);
    expect(posti[1], 1);
    expect(posti[4], 1);
    expect(posti[2], 3);
    expect(posti.containsKey(3), isFalse);

    expect(
      [for (final p in ordinaPartecipanti(tutti, OrdineLista.classifica)) p.id],
      [1, 4, 2, 3],
    );
    expect(
      [for (final p in ordinaPartecipanti(tutti, OrdineLista.artista)) p.nome],
      ['Aldo', 'Bianca', 'Ciro', 'Dario'],
    );
    expect(
      [
        for (final p in ordinaPartecipanti(tutti, OrdineLista.canzone))
          p.titolo,
      ],
      ['Alba', 'Notte', 'Onda', 'Zeta'],
    );
    expect(
      [for (final p in ordinaPartecipanti(tutti, OrdineLista.uscita)) p.nome],
      ['Aldo', 'Bianca', 'Ciro', 'Dario'],
    );
    expect(
      [
        for (final p in ordinaPartecipanti(
          tutti,
          OrdineLista.mio,
          utenteId: '2',
        ))
          p.nome,
      ],
      ['Aldo', 'Bianca', 'Ciro', 'Dario'],
    );
  });

  test('l\'ordine scelto resta salvato', () async {
    await OrdineListaController.instance.seleziona(OrdineLista.canzone);
    await OrdineListaController.instance.load(notify: false);
    expect(OrdineListaController.instance.ordine, OrdineLista.canzone);
  });

  testWidgets('la card mostra media e voto, e l\'ordine si può cambiare', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => _blocco(anno, '883'),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ordina'), findsOneWidget);
    expect(find.text('Classifica'), findsNothing);
    expect(find.text('—'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Posizione 1'), findsNothing);

    await tester.tap(find.byTooltip('Ordina'));
    await tester.pumpAndSettle();
    expect(find.text('Classifica'), findsOneWidget);
    expect(find.text('Artista'), findsOneWidget);
    expect(find.text('Canzone'), findsOneWidget);
    expect(find.text('Uscita'), findsOneWidget);
    expect(find.text('Il mio voto'), findsOneWidget);

    await tester.tap(find.text('Canzone'));
    await tester.pumpAndSettle();
    expect(OrdineListaController.instance.ordine, OrdineLista.canzone);
  });

  testWidgets('un cambiamento ricarica i voti una sola volta', (tester) async {
    var chiamate = 0;
    void Function()? cambiamento;
    final ascolto = AscoltoEdizione.manuale(
      apri: (anno, onCambio, onCaduta) {
        cambiamento = onCambio;
        return Object();
      },
      chiudiCanale: (_) {},
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async {
            chiamate += 1;
            return _blocco(anno, 'Volta $chiamate');
          },
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(ascolto: ascolto, loadUtenti: _roberto),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pump();
    await tester.pump();

    expect(chiamate, 1);
    expect(find.text('Volta 1'), findsOneWidget);
    expect(find.byTooltip('Aggiorna'), findsOneWidget);
    expect(cambiamento, isNotNull);

    cambiamento!();
    cambiamento!();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(chiamate, 2);
    expect(find.text('Volta 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Aggiorna'));
    await tester.pump();
    await tester.pump();
    expect(chiamate, 3);
    expect(find.text('Volta 3'), findsOneWidget);
  });

  testWidgets('sulla scheda le liste seguono i voti anche a pagina aperta', (
    tester,
  ) async {
    var chiamate = 0;
    void Function()? cambiamento;
    final ascolto = AscoltoEdizione.manuale(
      apri: (anno, onCambio, onCaduta) {
        cambiamento = onCambio;
        return Object();
      },
      chiudiCanale: (_) {},
    );
    Voto voto(int id, String utente, String nome, double valore) {
      return Voto(
        id: id,
        partecipanteId: 2027,
        anno: 2027,
        utenteId: utente,
        valore: valore,
        nome: nome,
      );
    }

    final primi = [
      voto(1, 'm', 'Marco', 9.5),
      voto(2, 'c', 'Chiara', 6),
      voto(3, 'l', 'Lea', 5.5),
    ];
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async {
            chiamate += 1;
            return EdizioneDati(
              edizione: Edizione(
                anno: anno,
                descrizione: 'Sanremo $anno',
                corrente: anno == 2027,
              ),
              partecipanti: [
                Partecipante(
                  id: anno,
                  anno: anno,
                  nome: '883',
                  titolo: 'Come mai',
                  voti: chiamate == 1
                      ? primi
                      : [...primi, voto(4, 'n', 'Nino', 1)],
                ),
              ],
            );
          },
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(ascolto: ascolto, loadUtenti: _roberto),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('poster-2027')));
    await tester.pumpAndSettle();

    final titolo = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.data == 'Come mai' &&
          widget.style?.fontSize == 32,
    );
    expect(titolo, findsOneWidget);
    expect(
      tester.getTopLeft(titolo).dy,
      lessThan(tester.getTopLeft(find.text('A chi piace')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Marco')).dy,
      lessThan(tester.getTopLeft(find.text('Chiara')).dy),
    );
    expect(find.text('Nino'), findsNothing);
    expect(find.text('Nessuno'), findsNothing);

    final marco = tester.widget<Text>(find.text('Marco')).style!.color!;
    final chiara = tester.widget<Text>(find.text('Chiara')).style!.color!;
    final lea = tester.widget<Text>(find.text('Lea')).style!.color!;
    expect(marco.computeLuminance(), lessThan(chiara.computeLuminance()));
    expect(lea.computeLuminance(), greaterThan(0.4));

    cambiamento!();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('Nino'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Nino')).dy,
      lessThan(tester.getTopLeft(find.text('Lea')).dy),
    );
    final nino = tester.widget<Text>(find.text('Nino')).style!.color!;
    expect(nino.computeLuminance(), lessThan(lea.computeLuminance()));
  });

  testWidgets('una lista lunga scorre dentro al suo pannello', (tester) async {
    tester.view.physicalSize = const Size(390, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => EdizioneDati(
            edizione: Edizione(
              anno: anno,
              descrizione: 'Sanremo $anno',
              corrente: anno == 2027,
            ),
            partecipanti: [
              Partecipante(
                id: anno,
                anno: anno,
                nome: '883',
                titolo: 'Come mai',
                voti: [
                  for (var i = 1; i <= 20; i++)
                    Voto(
                      id: i,
                      partecipanteId: anno,
                      anno: anno,
                      utenteId: 'u$i',
                      valore: 8,
                      nome: 'Persona ${i.toString().padLeft(2, '0')}',
                    ),
                ],
              ),
            ],
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('poster-2027')));
    await tester.pumpAndSettle();

    expect(find.text('Persona 01'), findsOneWidget);
    expect(find.text('Persona 20'), findsNothing);
    expect(find.text('Nessuno'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Persona 20'),
      80,
      scrollable: find.descendant(
        of: find.byKey(const Key('lista-A chi piace')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
    expect(find.text('Persona 20'), findsOneWidget);
    expect(find.text('Nessuno'), findsOneWidget);
  });

  testWidgets('l\'ascolto resta sull\'edizione e si riapre se cade', (
    tester,
  ) async {
    final anni = <int>[];
    var chiusure = 0;
    void Function()? caduta;
    final ascolto = AscoltoEdizione.manuale(
      apri: (anno, onCambio, onCaduta) {
        anni.add(anno);
        caduta = onCaduta;
        return anno;
      },
      chiudiCanale: (_) => chiusure++,
    );

    ascolto.ascolta(2027, () {});
    ascolto.ascolta(2027, () {});
    expect(anni, [2027]);
    expect(chiusure, 0);

    ascolto.ascolta(2026, () {});
    expect(anni, [2027, 2026]);
    expect(chiusure, 1);

    caduta!();
    await tester.pump(const Duration(seconds: 2));
    expect(anni, [2027, 2026, 2026]);
    expect(chiusure, 2);

    ascolto.chiudi();
    expect(chiusure, 3);
    await tester.pump(const Duration(seconds: 2));
    expect(anni, [2027, 2026, 2026]);
  });

  testWidgets('solo l\'amministratore vede modifica ed elimina', (
    tester,
  ) async {
    Future<List<Utente>> admin() async => const [
      Utente(
        id: '1',
        nome: 'Roberto',
        immaginePath: null,
        amministratore: true,
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => _blocco(anno, '883'),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: admin,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    expect(find.byType(Slidable), findsOneWidget);
    expect(find.byTooltip('Nuovo partecipante'), findsOneWidget);
    expect(find.text('Modifica'), findsNothing);

    await tester.tap(find.byTooltip('Nuovo partecipante'));
    await tester.pumpAndSettle();
    expect(find.text('Nuovo partecipante'), findsOneWidget);
    expect(find.text('Salva'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Slidable), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Modifica'), findsOneWidget);
    expect(
      tester
          .widget<CustomSlidableAction>(
            find.widgetWithText(CustomSlidableAction, 'Modifica'),
          )
          .backgroundColor,
      const Color(0xFFF5C400),
    );

    await tester.drag(find.byType(Slidable), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Elimina'), findsOneWidget);
    expect(find.text('Modifica'), findsNothing);
    expect(
      tester
          .widget<CustomSlidableAction>(
            find.widgetWithText(CustomSlidableAction, 'Elimina'),
          )
          .backgroundColor,
      const Color(0xFFD32F2F),
    );
  });

  testWidgets(
    'col mouse si trascina per riordinare quando l\'ordine è uscita',
    (tester) async {
      final dati = EdizioneDati(
        edizione: const Edizione(
          anno: 2027,
          descrizione: 'Sanremo 2027',
          corrente: true,
        ),
        partecipanti: const [
          Partecipante(
            id: 1,
            anno: 2027,
            nome: 'Primo',
            titolo: 'Uno',
            ordine: 1,
          ),
          Partecipante(
            id: 2,
            anno: 2027,
            nome: 'Secondo',
            titolo: 'Due',
            ordine: 2,
          ),
        ],
      );
      var letture = 0;
      final ricarica = Completer<EdizioneDati>();
      Future<List<Utente>> admin() async => const [
        Utente(
          id: '1',
          nome: 'Roberto',
          immaginePath: null,
          amministratore: true,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => EdizioneScope(
            loadEdizioni: _dueEdizioni,
            loadDati: (anno) {
              letture += 1;
              if (letture == 1) return Future.value(dati);
              return ricarica.future;
            },
            child: child ?? const SizedBox.shrink(),
          ),
          home: SanremoHomePage(
            ascolto: AscoltoEdizione.silenzioso(),
            loadUtenti: admin,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Roberto'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ordina'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Uscita').last);
      await tester.pumpAndSettle();

      expect(OrdineListaController.instance.ordine, OrdineLista.uscita);
      final primo = tester.getCenter(find.byKey(const ValueKey('poster-1')));
      final secondo = tester.getCenter(find.byKey(const ValueKey('poster-2')));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(primo);
      await tester.pump();

      await mouse.down(primo);
      await mouse.moveBy(const Offset(4, 2));
      await tester.pump();
      expect(letture, 1);

      await mouse.moveTo(secondo);
      await tester.pump();
      await mouse.up();
      await tester.pump();
      expect(letture, 2);
      ricarica.complete(dati);
      await tester.pump();
      expect(find.text('Non riesco a salvare l\'ordine.'), findsOneWidget);
      await mouse.removePointer();
    },
  );

  testWidgets('all\'avvio si entra con l\'utente ricordato', (tester) async {
    SharedPreferences.setMockInitialValues({SessioneLocale.chiave: '1'});
    final richieste = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async {
            richieste.add(anno);
            return _blocco(anno, '883');
          },
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(richieste, [2027]);
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);
    expect(find.text('Canzone 2027'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indietro'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Open navigation menu'), findsNothing);
    expect(find.text('Roberto'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(SessioneLocale.chiave), '1');
  });

  testWidgets('esci dimentica l\'utente ricordato', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => _blocco(anno, '883'),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profilo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Esci'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Esci'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Open navigation menu'), findsNothing);
    expect(find.text('Roberto'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(SessioneLocale.chiave), isNull);
  });

  test('il voto si legge a mezzi punti e il link YouTube diventa un id', () {
    expect(leggiVoto('7,5'), 7.5);
    expect(leggiVoto('7.2'), 7);
    expect(leggiVoto('11'), isNull);
    expect(formatoVoto(7), '7');
    expect(formatoVoto(7.5), '7,5');
    expect(votoSuccessivo(null, 1), 0.5);
    expect(votoSuccessivo(0, 1), 0.5);
    expect(votoSuccessivo(0.5, -1), 0);
    expect(votoSuccessivo(10, 1), 10);
    expect(votoSuccessivo(0, -1), 0);
    expect(
      idVideoYoutube('https://www.youtube.com/watch?v=ThGCZN1HPbE'),
      'ThGCZN1HPbE',
    );
    expect(idVideoYoutube('https://youtu.be/ThGCZN1HPbE'), 'ThGCZN1HPbE');
    expect(idVideoYoutube(''), isNull);
    expect(chiPiace(const []).isEmpty, isTrue);
    final voti = [
      const Voto(
        id: 1,
        partecipanteId: 1,
        anno: 2027,
        utenteId: 'c',
        valore: 6,
        nome: 'Chiara',
      ),
      const Voto(
        id: 2,
        partecipanteId: 1,
        anno: 2027,
        utenteId: 'm',
        valore: 9.5,
        nome: 'Marco',
      ),
      const Voto(
        id: 3,
        partecipanteId: 1,
        anno: 2027,
        utenteId: 'l',
        valore: 5.5,
        nome: 'Lea',
      ),
      const Voto(
        id: 4,
        partecipanteId: 1,
        anno: 2027,
        utenteId: 'n',
        valore: 2,
        nome: 'Nino',
      ),
      const Voto(
        id: 5,
        partecipanteId: 1,
        anno: 2027,
        utenteId: 'a',
        valore: 2,
        nome: 'Ada',
      ),
    ];
    expect([for (final voto in chiPiace(voti)) voto.nome], ['Marco', 'Chiara']);
    expect(
      [for (final voto in chiNonPiace(voti)) voto.nome],
      ['Ada', 'Nino', 'Lea'],
    );
    expect(intensitaPiace(10), 1);
    expect(intensitaPiace(6), 0);
    expect(intensitaPiace(9.5), greaterThan(intensitaPiace(6)));
    expect(intensitaNonPiace(0), 1);
    expect(intensitaNonPiace(5.5), 0);
    expect(intensitaNonPiace(2), greaterThan(intensitaNonPiace(5.5)));
    expect(mediaPonderata([10, 6, 6, 6]), 6);
    expect(mediaPonderata([10, 7, 4]), 7);
    expect(mediaPonderata([10, 6]), 8);
    expect(mediaPonderata(const []), isNull);
    final voci = vociClassifica([
      Partecipante(
        id: 1,
        anno: 2027,
        nome: 'Bianchi',
        titolo: 'Uno',
        voti: [_voto(1, 8)],
      ),
      Partecipante(
        id: 2,
        anno: 2027,
        nome: 'Alfa',
        titolo: 'Due',
        voti: [_voto(2, 8)],
      ),
      Partecipante(
        id: 3,
        anno: 2027,
        nome: 'Neri',
        titolo: 'Tre',
        voti: [_voto(3, 5)],
      ),
    ], (partecipante) => partecipante.media);
    expect(voci.map((voce) => voce.posto).toList(), [1, 1, 3]);
    expect(voci.first.partecipante.autore, 'Alfa');
    final rosso = coloreVoto(0);
    final giallo = coloreVoto(5);
    final verde = coloreVoto(10);
    expect(rosso.r, greaterThan(0.9));
    expect(rosso.g, lessThan(0.2));
    expect(giallo.r, greaterThan(0.8));
    expect(giallo.g, greaterThan(0.8));
    expect(verde.g, greaterThan(verde.r));
    expect(verde.g, greaterThan(0.7));
  });

  test('i voti arrivano dentro al partecipante', () {
    final partecipante = Partecipante.fromMap({
      'id': 16,
      'anno': 2027,
      'nome': '883',
      'titolo': 'Come mai',
      'storia': 'Due ragazzi di Pavia.',
      'voti': [
        {
          'id': 1,
          'partecipante_id': 16,
          'anno': 2027,
          'utente_id': 'abc',
          'voto': '7.5',
          'utenti': {'nome': 'Roberto'},
        },
      ],
    });
    expect(partecipante.votoDi('abc'), 7.5);
    expect(partecipante.storia, 'Due ragazzi di Pavia.');
    expect(
      partecipante
          .conVoto(
            const Voto(
              id: 2,
              partecipanteId: 16,
              anno: 2027,
              utenteId: 'abc',
              valore: 8,
            ),
          )
          .storia,
      'Due ragazzi di Pavia.',
    );
    expect(partecipante.voti.single.nome, 'Roberto');
    expect(
      partecipante
          .conVoto(
            const Voto(
              id: 2,
              partecipanteId: 16,
              anno: 2027,
              utenteId: 'abc',
              valore: 8,
            ),
          )
          .voti
          .single
          .nome,
      'Roberto',
    );
    expect(partecipante.media, 7.5);
    expect(partecipante.senzaVoto('abc').votoDi('abc'), isNull);
    expect(partecipante.senzaVoto('abc').voti, isEmpty);
    expect(
      partecipante
          .conVoto(
            const Voto(
              id: 2,
              partecipanteId: 16,
              anno: 2027,
              utenteId: 'abc',
              valore: 8,
            ),
          )
          .votoDi('abc'),
      8,
    );
  });

  test('i commenti restano in ordine e sopravvivono al voto', () {
    final prima = Commento(
      id: 1,
      partecipanteId: 16,
      anno: 2027,
      utenteId: 'a',
      testo: 'Prima',
      creatoIl: DateTime.utc(2026, 12, 11, 10),
      nome: 'Roberto',
    );
    final dopo = Commento(
      id: 2,
      partecipanteId: 16,
      anno: 2027,
      utenteId: 'b',
      testo: 'Dopo',
      creatoIl: DateTime.utc(2026, 12, 11, 11),
      nome: 'France',
    );
    expect(commentiInOrdine([dopo, prima]).map((commento) => commento.testo), [
      'Prima',
      'Dopo',
    ]);
    final partecipante = Partecipante.fromMap({
      'id': 16,
      'anno': 2027,
      'nome': '883',
      'titolo': 'Come mai',
      'commenti': [
        {
          'id': 1,
          'partecipante_id': 16,
          'anno': 2027,
          'utente_id': 'a',
          'testo': 'Prima',
          'creato_il': '2026-12-11T10:00:00Z',
          'utenti': {'nome': 'Roberto', 'immagine_path': null},
        },
      ],
    });
    expect(partecipante.commenti.single.nome, 'Roberto');
    expect(
      partecipante
          .conVoto(
            const Voto(
              id: 3,
              partecipanteId: 16,
              anno: 2027,
              utenteId: 'a',
              valore: 8,
            ),
          )
          .commenti
          .single
          .testo,
      'Prima',
    );
    expect(partecipante.conCommento(dopo).commenti, hasLength(2));
    expect(partecipante.conCommento(prima).commenti, hasLength(1));
  });

  testWidgets('il back fisico torna alla schermata precedente', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => EdizioneDati(
            edizione: Edizione(
              anno: anno,
              descrizione: 'Sanremo $anno',
              corrente: anno == 2027,
            ),
            partecipanti: [
              Partecipante(
                id: 7,
                anno: anno,
                nome: '883',
                titolo: 'Come mai',
                testo: anno == 2027 ? 'Prima riga\n\nSeconda riga' : null,
                url: anno == 2027
                    ? 'https://www.youtube.com/watch?v=ThGCZN1HPbE'
                    : null,
              ),
            ],
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Testo'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('poster-7')));
    await tester.pumpAndSettle();
    expect(find.text('A chi piace'), findsOneWidget);
    expect(find.byTooltip('Testo'), findsOneWidget);
    expect(find.byTooltip('Videoclip'), findsOneWidget);

    await tester.tap(find.byTooltip('Testo'));
    await tester.pumpAndSettle();
    expect(find.text('Prima riga\n\nSeconda riga'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('A chi piace'), findsOneWidget);
    expect(find.text('Prima riga\n\nSeconda riga'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('poster-7')), findsOneWidget);
    expect(find.text('A chi piace'), findsNothing);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('Indietro'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Indietro'), findsNothing);
    expect(find.byKey(const ValueKey('poster-7')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Roberto'), findsOneWidget);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
  });

  testWidgets('la storia si apre dalla scheda e indietro ci torna', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => EdizioneDati(
            edizione: Edizione(
              anno: anno,
              descrizione: 'Sanremo $anno',
              corrente: anno == 2027,
            ),
            partecipanti: [
              Partecipante(
                id: 7,
                anno: anno,
                nome: 'Luca',
                cognome: 'Carboni',
                titolo: 'La nostra storia',
                storia: anno == 2027
                    ? 'Prima di essere famoso lascia un testo in un\'osteria.\n\nA Sanremo, come concorrente, non c\'è mai salito.'
                    : null,
              ),
            ],
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: SanremoHomePage(
          ascolto: AscoltoEdizione.silenzioso(),
          loadUtenti: _roberto,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Storia'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('poster-7')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Storia'), findsOneWidget);
    expect(find.text('Luca Carboni'), findsOneWidget);

    await tester.tap(find.byTooltip('Storia'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('lascia un testo in un\'osteria'),
      findsOneWidget,
    );
    expect(find.text('A chi piace'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('A chi piace'), findsOneWidget);
    expect(find.textContaining('lascia un testo in un\'osteria'), findsNothing);
  });

  testWidgets('i commenti stanno a destra e il mio messaggio è a destra', (
    tester,
  ) async {
    String? inviato;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => EdizioneDati(
            edizione: Edizione(
              anno: anno,
              descrizione: 'Sanremo $anno',
              corrente: anno == 2027,
            ),
            partecipanti: [
              Partecipante(
                id: anno,
                anno: anno,
                nome: '883',
                titolo: 'Come mai',
                commenti: anno == 2027 ? _dueMessaggi() : const [],
              ),
            ],
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: _SchedaCommenti(
          onInvia: (testo) async {
            inviato = testo;
            return _messaggio(
              id: 9,
              utenteId: '1',
              nome: 'Roberto',
              testo: testo,
              ora: 13,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byKey(const Key('chat'))).dx,
      greaterThan(tester.getTopRight(find.text('A chi piace')).dx),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('avatar-1'))).dx,
      lessThan(tester.getTopLeft(find.byKey(const Key('bolla-1'))).dx),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('bolla-2'))).dx,
      greaterThan(tester.getTopLeft(find.byKey(const Key('avatar-1'))).dx),
    );
    expect(
      tester.getTopRight(find.byKey(const Key('avatar-2'))).dx,
      greaterThan(tester.getTopRight(find.byKey(const Key('bolla-2'))).dx),
    );
    expect(find.text('France'), findsOneWidget);
    expect(find.text('Bella'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('chat'))).height, lessThan(220));
    expect(
      tester.getTopLeft(find.text('Come mai')).dy,
      greaterThan(tester.getBottomLeft(find.byTooltip('Indietro')).dy + 10),
    );

    await tester.tap(find.byTooltip('Scrivi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('commento-testo')), 'Ancora');
    await tester.pump();
    await tester.tap(find.byTooltip('Invia'));
    await tester.pumpAndSettle();
    expect(inviato, 'Ancora');
    expect(find.text('Ancora'), findsOneWidget);
    expect(find.byTooltip('Scrivi'), findsOneWidget);
  });

  testWidgets('sul telefono la chat scorre e in sola lettura non si scrive', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: () async => const [
            Edizione(anno: 2027, descrizione: 'Sanremo 2027', corrente: true),
            Edizione(anno: 2026, descrizione: 'Sanremo 2026', corrente: false),
          ],
          loadDati: (anno) async => EdizioneDati(
            edizione: Edizione(
              anno: anno,
              descrizione: 'Sanremo $anno',
              corrente: anno == 2027,
            ),
            partecipanti: [
              Partecipante(
                id: 7,
                anno: anno,
                nome: '883',
                titolo: 'Come mai',
                commenti: [
                  for (var i = 1; i <= 20; i++)
                    _messaggio(
                      id: i,
                      utenteId: i.isEven ? '1' : 'f',
                      nome: i.isEven ? 'Roberto' : 'France',
                      testo: 'Messaggio ${i.toString().padLeft(2, '0')}',
                      ora: i,
                    ),
                ],
              ),
            ],
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: const _SchedaCommenti(partecipanteId: 7),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Messaggio 20'), findsOneWidget);
    expect(find.text('Messaggio 01'), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const Key('chat'))).dx,
      greaterThan(tester.getTopRight(find.text('A chi piace')).dx),
    );
    expect(find.byTooltip('Scrivi'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Messaggio 01'),
      40,
      scrollable: find.descendant(
        of: find.byKey(const Key('chat-messaggi')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Messaggio 01'), findsOneWidget);

    EdizioneScope.maybeOf(
      tester.element(find.byKey(const Key('chat'))),
    )!.carica(
      const Edizione(anno: 2026, descrizione: 'Sanremo 2026', corrente: false),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Scrivi'), findsNothing);
    expect(find.textContaining('Messaggio'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le frecce salvano il voto a mezzi punti', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => EdizioneScope(
          loadEdizioni: _dueEdizioni,
          loadDati: (anno) async => _blocco(anno, '883'),
          child: child ?? const SizedBox.shrink(),
        ),
        home: const _ApreScheda(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Testo'), findsNothing);
    expect(find.byTooltip('Videoclip'), findsNothing);
    expect(find.byTooltip('Storia'), findsNothing);
    expect(find.text('—'), findsOneWidget);
    await tester.tap(find.byTooltip('Aumenta'));
    await tester.pumpAndSettle();
    expect(find.text('0,5'), findsWidgets);
    expect(find.text('Media 0,5 · 1 voto'), findsOneWidget);

    await tester.tap(find.byTooltip('Aumenta'));
    await tester.pumpAndSettle();
    expect(find.text('Media 1 · 1 voto'), findsOneWidget);

    await tester.tap(find.byTooltip('Diminuisci'));
    await tester.pumpAndSettle();
    expect(find.text('Media 0,5 · 1 voto'), findsOneWidget);

    await tester.tap(find.byTooltip('Diminuisci'));
    await tester.pumpAndSettle();
    expect(find.text('—'), findsOneWidget);
    expect(find.textContaining('Media'), findsNothing);
  });

  testWidgets('il videoclip torna indietro sulla scheda', (tester) async {
    const partecipante = Partecipante(
      id: 7,
      anno: 2027,
      nome: '883',
      titolo: 'Come mai',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => VideoPagina(
                      partecipante: partecipante,
                      videoId: 'ThGCZN1HPbE',
                      player: (id) => Text('player $id'),
                    ),
                  ),
                );
              },
              child: const Text('Apri'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Apri'));
    await tester.pumpAndSettle();
    expect(find.text('player ThGCZN1HPbE'), findsOneWidget);
    expect(find.text('Come mai'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Apri'), findsOneWidget);
    expect(find.text('player ThGCZN1HPbE'), findsNothing);
  });

  testWidgets('il videoclip si gira solo se si preme Orizzontale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const partecipante = Partecipante(
      id: 7,
      anno: 2027,
      nome: '883',
      titolo: 'Come mai',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VideoPagina(
          partecipante: partecipante,
          videoId: 'ThGCZN1HPbE',
          player: (id) => Text('player $id'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Orizzontale'), findsOneWidget);
    expect(find.text('Apri su YouTube'), findsOneWidget);

    await tester.tap(find.text('Orizzontale'));
    await tester.pumpAndSettle();
    expect(find.text('Apri su YouTube'), findsNothing);
    expect(find.byTooltip('Verticale'), findsOneWidget);
    final player = tester.getSize(find.byKey(const Key('video-player')));
    expect(player.width, greaterThan(player.height));
    expect(player.width / player.height, closeTo(16 / 9, 0.05));

    await tester.tap(find.byTooltip('Verticale'));
    await tester.pumpAndSettle();
    expect(find.text('Orizzontale'), findsOneWidget);
    expect(find.text('Apri su YouTube'), findsOneWidget);
  });
}

Commento _messaggio({
  required int id,
  required String utenteId,
  required String nome,
  required String testo,
  required int ora,
}) {
  return Commento(
    id: id,
    partecipanteId: 2027,
    anno: 2027,
    utenteId: utenteId,
    testo: testo,
    creatoIl: DateTime.utc(2026, 12, 11, ora),
    nome: nome,
  );
}

List<Commento> _dueMessaggi() {
  return [
    _messaggio(id: 1, utenteId: 'f', nome: 'France', testo: 'Bella', ora: 10),
    _messaggio(id: 2, utenteId: '1', nome: 'Roberto', testo: 'La mia', ora: 11),
  ];
}

class _SchedaCommenti extends StatefulWidget {
  const _SchedaCommenti({this.onInvia, this.partecipanteId = 2027});

  final Future<Commento> Function(String testo)? onInvia;
  final int partecipanteId;

  @override
  State<_SchedaCommenti> createState() => _SchedaCommentiState();
}

class _SchedaCommentiState extends State<_SchedaCommenti> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      EdizioneScope.maybeOf(context)?.apriPredefinita();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PartecipantePagina(
      partecipanteId: widget.partecipanteId,
      utenteId: '1',
      commenta: widget.onInvia == null
          ? null
          : ({
              required partecipanteId,
              required anno,
              required utenteId,
              required testo,
            }) {
              return widget.onInvia!(testo);
            },
    );
  }
}

class _ApreScheda extends StatefulWidget {
  const _ApreScheda();

  @override
  State<_ApreScheda> createState() => _ApreSchedaState();
}

class _ApreSchedaState extends State<_ApreScheda> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      EdizioneScope.maybeOf(context)?.apriPredefinita();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PartecipantePagina(
      partecipanteId: 2027,
      utenteId: '1',
      player: (id) => Text('player $id'),
      salva:
          ({
            required partecipanteId,
            required anno,
            required utenteId,
            required valore,
          }) async {
            return Voto(
              id: 1,
              partecipanteId: partecipanteId,
              anno: anno,
              utenteId: utenteId,
              valore: valore,
            );
          },
    );
  }
}
