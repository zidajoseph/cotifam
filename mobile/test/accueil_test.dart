import 'package:cotifam/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets("l'accueil présente Cotifam et la version", (tester) async {
    await tester.pumpWidget(const CotifamApp());

    expect(find.text('Cotifam'), findsOneWidget);
    expect(find.text('Version de test locale'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('un petit écran avec de grands caractères ne déborde pas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const CotifamApp());

    expect(tester.takeException(), isNull);
  });
}
