import 'package:flutter_test/flutter_test.dart';
import 'package:sanremo/main.dart';

void main() {
  testWidgets('mostra la pagina bianca', (tester) async {
    await tester.pumpWidget(const SanremoApp());
    expect(find.byType(SanremoHomePage), findsOneWidget);
  });
}
