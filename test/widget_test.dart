import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanremo/card_size_controller.dart';
import 'package:sanremo/card_size_layout.dart';
import 'package:sanremo/edizioni/edizione.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sanremo/edizioni/edizione_dati.dart';
import 'package:sanremo/edizioni/edizione_scope.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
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
  });

  testWidgets('mostra la schermata di scelta', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SanremoHomePage(loadUtenti: _nessunUtente)),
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
        home: SanremoHomePage(loadUtenti: _roberto),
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
    expect(
      tester.getSize(find.byKey(const Key('edizioni-lista'))).height,
      lessThan(80),
    );
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.tap(find.text('Sanremo 2026'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text('In corso'), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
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
        home: SanremoHomePage(loadUtenti: _roberto),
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
          home: SanremoHomePage(loadUtenti: _roberto),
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
        home: SanremoHomePage(loadUtenti: _roberto),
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
        home: SanremoHomePage(loadUtenti: admin),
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
        home: SanremoHomePage(loadUtenti: _roberto),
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
        home: SanremoHomePage(loadUtenti: _roberto),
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
    expect(votoSuccessivo(null, 1), 0);
    expect(votoSuccessivo(0, 1), 0.5);
    expect(votoSuccessivo(10, 1), 10);
    expect(votoSuccessivo(0, -1), 0);
    expect(
      idVideoYoutube('https://www.youtube.com/watch?v=ThGCZN1HPbE'),
      'ThGCZN1HPbE',
    );
    expect(idVideoYoutube('https://youtu.be/ThGCZN1HPbE'), 'ThGCZN1HPbE');
    expect(idVideoYoutube(''), isNull);
  });

  test('i voti arrivano dentro al partecipante', () {
    final partecipante = Partecipante.fromMap({
      'id': 16,
      'anno': 2027,
      'nome': '883',
      'titolo': 'Come mai',
      'voti': [
        {
          'id': 1,
          'partecipante_id': 16,
          'anno': 2027,
          'utente_id': 'abc',
          'voto': '7.5',
        },
      ],
    });
    expect(partecipante.votoDi('abc'), 7.5);
    expect(partecipante.media, 7.5);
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
        home: SanremoHomePage(loadUtenti: _roberto),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Roberto'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Testo'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('poster-7')));
    await tester.pumpAndSettle();
    expect(find.text('Il tuo voto'), findsOneWidget);
    expect(find.byTooltip('Testo'), findsOneWidget);
    expect(find.byTooltip('Videoclip'), findsOneWidget);

    await tester.tap(find.byTooltip('Testo'));
    await tester.pumpAndSettle();
    expect(find.text('Prima riga\n\nSeconda riga'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Il tuo voto'), findsOneWidget);
    expect(find.text('Prima riga\n\nSeconda riga'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('poster-7')), findsOneWidget);
    expect(find.text('Il tuo voto'), findsNothing);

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
    expect(find.text('—'), findsOneWidget);
    await tester.tap(find.byTooltip('Aumenta'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsWidgets);
    expect(find.text('Media 0 · 1 voto'), findsOneWidget);

    await tester.tap(find.byTooltip('Aumenta'));
    await tester.pumpAndSettle();
    expect(find.text('0,5'), findsWidgets);
    expect(find.text('Media 0,5 · 1 voto'), findsOneWidget);

    await tester.tap(find.byTooltip('Diminuisci'));
    await tester.pumpAndSettle();
    expect(find.text('Media 0 · 1 voto'), findsOneWidget);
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
