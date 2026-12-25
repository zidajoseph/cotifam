import 'package:cotifam/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'outils.dart';

Future<void> afficher(WidgetTester tester, Telephone t) async {
  await tester.pumpWidget(CotifamApp(key: UniqueKey(), app: t.app));
  await tester.pumpAndSettle();
}

/// Laisse la base et les fichiers travailler : chaque lecture ou écriture
/// réelle a besoin d'un tour.
Future<void> attendre(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
    await tester.idle();
  }
  await tester.pumpAndSettle();
}

Future<void> toucher(WidgetTester tester, Finder cible) async {
  // Un champ actif ramènerait la page à lui.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  // Une longue liste ne construit que ce qu'elle montre.
  if (cible.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      cible,
      100,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(cible);
  await tester.pumpAndSettle();
  await tester.tap(cible);
  await attendre(tester);
}

Future<void> ecrire(WidgetTester tester, String champ, String texte) =>
    tester.enterText(find.byKey(ValueKey(champ)), texte);

/// Plus petit téléphone prévu, avec le plus gros texte.
void petitEcran(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 480);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// Ouvre une page, vérifie que rien ne déborde, puis revient.
Future<void> visiterPage(WidgetTester tester, String bouton) async {
  await tester.scrollUntilVisible(
    find.text(bouton),
    80,
    scrollable: find.byType(Scrollable).last,
  );
  await toucher(tester, find.text(bouton));
  expect(tester.takeException(), isNull, reason: bouton);
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}
