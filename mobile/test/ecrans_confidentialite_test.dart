import 'package:cotifam/accueil/page_confidentialite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'outils.dart';
import 'outils_ecran.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  late Telephone t;
  setUp(() async {
    final dossier = await dossierTemporaire();
    t = await Telephone.ouvrir(chemin: '${dossier.path}/cotifam.db');
  });

  testWidgets('lisible avant de créer une famille', (tester) async {
    await afficher(tester, t);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    // L'heure et la batterie, en clair sur le fond bordeaux.
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    await toucher(tester, find.text('Confidentialité'));
    expect(find.text('Tout reste sur ce téléphone'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await toucher(tester, find.text('Lire la politique complète'));
    expect(t.exterieur.page, PageConfidentialite.politique);
    await toucher(tester, find.byType(BackButton));
    petitEcran(tester);
    await tester.pumpAndSettle();
    await visiterPage(tester, 'Confidentialité');
  });

  testWidgets('ouverte à un membre sans aucun droit', (tester) async {
    await tester.runAsync(() async {
      await t.creer();
      final m = await t.ajouter('Rasmata Kaboré');
      await t.app.codes.definir(t.membre('Aminata Sawadogo'), '1111');
      await t.app.codes.definir(m, '2222');
      await t.app.codes.ouvrir(m.id, '2222');
    });
    await afficher(tester, t);
    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Confidentialité'));
    await toucher(tester, find.text('Lire la politique complète'));
    expect(t.exterieur.page, PageConfidentialite.politique);
  });
}
