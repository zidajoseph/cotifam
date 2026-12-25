import 'package:cotifam/cagnottes/modeles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'grande_famille.dart';
import 'outils.dart';
import 'outils_ecran.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  late Telephone t;
  setUp(() async {
    final dossier = await dossierTemporaire();
    t = await Telephone.ouvrir(chemin: '${dossier.path}/cotifam.db');
    await t.creer();
    await t.ajouter('Boukary Sawadogo', palier: 'B', numeros: ['70000004']);
    await t.ajouter('Rasmata Kaboré', palier: 'C');
    await t.allerAu(2027, 1, 5);
  });

  testWidgets('envoyer un rappel par WhatsApp, ou autrement', (tester) async {
    await afficher(tester, t);
    await toucher(tester, find.text('Rappels'));
    await toucher(tester, find.text('Boukary Sawadogo'));
    t.exterieur.avecWhatsapp = false;
    await toucher(tester, find.textContaining('WhatsApp, 70'));
    expect(find.text('WhatsApp ne s’est pas ouvert.'), findsOneWidget);
    t.exterieur.avecWhatsapp = true;
    await toucher(tester, find.textContaining('WhatsApp, 70'));
    expect(t.exterieur.messages.single.$1, '70000004');
    expect(t.exterieur.messages.single.$2, startsWith('Bonjour Boukary,'));
    expect(find.textContaining('Rappel ouvert'), findsOneWidget);

    await toucher(tester, find.text('Rasmata Kaboré'));
    expect(find.textContaining('WhatsApp,'), findsNothing);
    await ecrire(tester, 'message', 'Un mot à moi');
    await toucher(tester, find.text('Autre application'));
    expect(t.exterieur.messages.last, (null, 'Un mot à moi'));
  });

  testWidgets('partager le tableau, en image et en PDF', (tester) async {
    await afficher(tester, t);
    await toucher(tester, find.text('Partager'));
    expect(find.text('Boukary Sawadogo'), findsNothing);
    expect(find.textContaining('0 membre sur 3'), findsOneWidget);
    await toucher(tester, find.text('Partager l’image'));
    expect(t.exterieur.nom, 'cotisations.png');
    await toucher(tester, find.text('Message pour le groupe'));
    expect(t.exterieur.messages.single.$2, isNot(contains('Boukary')));

    await toucher(tester, find.text('Responsables'));
    expect(find.text('Boukary Sawadogo (B)'), findsOneWidget);
    await toucher(tester, find.text('Partager en PDF'));
    // Le PDF se prépare à part : on lui laisse le temps.
    for (
      var i = 0;
      i < 100 && t.exterieur.nom != 'cotisations-detail.pdf';
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(t.exterieur.nom, 'cotisations-detail.pdf');
    expect(t.exterieur.octets!.sublist(0, 4), '%PDF'.codeUnits);

    await toucher(tester, find.text('Janvier 2027').first);
    await toucher(tester, find.text('Décembre 2026').last);
    expect(find.text('Décembre 2026'), findsWidgets);
  });

  testWidgets('l’image d’une grande famille reste lisible par un téléphone', (
    tester,
  ) async {
    final grande = await Telephone.ouvrir();
    await tester.runAsync(() async {
      await remplirGrandeFamille(grande.app);
      await grande.app.ouvrir();
    });
    await afficher(tester, grande);
    await toucher(tester, find.text('Partager'));
    await toucher(tester, find.text('Responsables'));
    await toucher(tester, find.text('Partager l’image'));
    final image = await tester.runAsync(
      () => decodeImageFromList(grande.exterieur.octets!),
    );
    // Au-delà, beaucoup de téléphones ne savent plus dessiner l'image.
    expect(image!.height, lessThanOrEqualTo(4096));
    expect(image.height, greaterThan(3500));
  });

  testWidgets('activer les notifications', (tester) async {
    await afficher(tester, t);
    await toucher(tester, find.text('Plus'));
    t.notifications.accepte = false;
    await toucher(tester, find.text('Notifications d’échéance'));
    expect(find.textContaining('refuse les notifications'), findsOneWidget);
    expect(t.app.avis.actifs, isFalse);
    t.notifications.accepte = true;
    await toucher(tester, find.text('Notifications d’échéance'));
    expect(t.app.avis.actifs, isTrue);
    expect(t.notifications.avis, isNotEmpty);
  });

  testWidgets('petit écran, grands caractères et contraste', (tester) async {
    await tester.runAsync(
      () => t.app.cagnottes.enregistrer(
        titre: 'Baptême',
        evenementId: 'naissance',
        participation: Participation.libre,
        participants: {t.membre('Rasmata Kaboré').id},
      ),
    );
    await afficher(tester, t);
    for (final page in ['Partager', 'Rappels']) {
      await toucher(tester, find.text(page));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await toucher(tester, find.byType(BackButton));
    }
    petitEcran(tester);
    await tester.pumpAndSettle();
    await visiterPage(tester, 'Partager');
    await visiterPage(tester, 'Rappels');
    await toucher(tester, find.text('Cagnottes'));
    await toucher(tester, find.text('Baptême'));
    await visiterPage(tester, 'Rappeler ceux qui restent (1)');
  });
}
