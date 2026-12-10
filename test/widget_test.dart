import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanremo/main.dart';
import 'package:sanremo/utenti/utente.dart';

Future<List<Utente>> _nessunUtente() async => const [];

void main() {
  testWidgets('mostra la schermata di scelta', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SanremoHomePage(loadUtenti: _nessunUtente)),
    );
    await tester.pump();
    expect(find.byType(SanremoHomePage), findsOneWidget);
  });
}
