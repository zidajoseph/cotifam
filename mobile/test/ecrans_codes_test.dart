import 'package:cotifam/codes/page_verrou.dart';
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
    await t.creer();
    await t.ajouter('Boukary Sawadogo');
  });

  Future<String> avecCodes() async {
    final secours = await t.app.codes.definir(
      t.membre('Aminata Sawadogo'),
      '1111',
    );
    await t.app.codes.definir(t.membre('Boukary Sawadogo'), '2222');
    return secours!;
  }

  Future<void> entrer(WidgetTester tester, String nom, String code) async {
    await toucher(tester, find.text(nom));
    await ecrire(tester, 'code', code);
    await toucher(tester, find.text('Ouvrir'));
  }

  void absence(WidgetTester tester, Duration duree) {
    for (final etat in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(etat);
    }
    t.maintenant = t.maintenant.add(duree);
    for (final etat in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(etat);
    }
  }

  testWidgets('créer les codes, verrouiller, ouvrir', (tester) async {
    await afficher(tester, t);
    expect(find.byTooltip('Verrouiller'), findsNothing);
    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Codes d’accès'));
    await toucher(tester, find.text('Aminata Sawadogo'));
    await ecrire(tester, 'nouveau-code', '1111');
    await ecrire(tester, 'encore-code', '1112');
    await toucher(tester, find.text('Créer le code'));
    expect(find.text('Les deux codes sont différents'), findsOneWidget);
    await ecrire(tester, 'encore-code', '1111');
    await toucher(tester, find.text('Créer le code'));
    expect(find.byKey(const ValueKey('code-secours')), findsOneWidget);
    await toucher(tester, find.text('C’est noté'));

    await toucher(tester, find.text('Boukary Sawadogo'));
    await ecrire(tester, 'nouveau-code', '2222');
    await ecrire(tester, 'encore-code', '2222');
    await toucher(tester, find.text('Créer le code'));
    expect(find.textContaining('A un code'), findsNWidgets(2));
    await toucher(tester, find.byType(BackButton));

    await toucher(tester, find.byTooltip('Verrouiller'));
    expect(find.text('Qui ouvre Cotifam ?'), findsOneWidget);
    expect(find.text('Historique'), findsNothing);
    await entrer(tester, 'Boukary Sawadogo', '9999');
    expect(find.text('Ce n’est pas le bon code.'), findsOneWidget);
    await ecrire(tester, 'code', '2222');
    await toucher(tester, find.text('Ouvrir'));
    expect(find.byType(PageVerrou), findsNothing);
    // Boukary consulte seulement.
    expect(find.text('Mon code'), findsOneWidget);
    expect(find.text('Cotisation'), findsNothing);
    expect(find.text('Sauvegarde'), findsNothing);
    expect(find.text('Notifications d’échéance'), findsNothing);
    await toucher(tester, find.text('Membres'));
    expect(find.text('Ajouter un membre'), findsNothing);
    await toucher(tester, find.text('Accueil'));
    expect(find.text('Rappels'), findsNothing);
  });

  testWidgets('une absence verrouille sans perdre la saisie', (tester) async {
    await tester.runAsync(avecCodes);
    await afficher(tester, t);
    await toucher(tester, find.text('Membres'));
    await toucher(tester, find.text('Ajouter un membre'));
    await ecrire(tester, 'nom', 'Issa');

    absence(tester, const Duration(minutes: 1));
    await attendre(tester);
    expect(find.byType(PageVerrou), findsNothing);

    absence(tester, const Duration(minutes: 4));
    await attendre(tester);
    expect(find.byType(PageVerrou), findsOneWidget);
    expect(find.text('Issa'), findsNothing);
    var sorties = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (appel) async {
        if (appel.method == 'SystemNavigator.pop') sorties++;
        return null;
      },
    );
    // Le bouton retour ferme la page « Code oublié », pas celles de derrière.
    await toucher(tester, find.text('Code oublié ?'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sorties, 1);
    expect(find.byType(PageVerrou), findsOneWidget);

    await entrer(tester, 'Aminata Sawadogo', '1111');
    expect(find.text('Issa'), findsOneWidget);

    // Une autre personne ne retrouve pas cette page.
    absence(tester, const Duration(minutes: 4));
    await attendre(tester);
    await entrer(tester, 'Boukary Sawadogo', '2222');
    expect(find.text('Issa'), findsNothing);
    expect(find.text('Famille Sawadogo'), findsOneWidget);
  });

  testWidgets('le geste retour ne ferme pas une page cachée', (tester) async {
    await tester.runAsync(avecCodes);
    await afficher(tester, t);
    await toucher(tester, find.text('Membres'));
    await toucher(tester, find.text('Ajouter un membre'));
    await ecrire(tester, 'nom', 'Issa');
    absence(tester, const Duration(minutes: 4));
    await attendre(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );

    // Depuis Android 14, le système annonce le geste avant de le valider.
    for (final (methode, donnees) in [
      (
        'startBackGesture',
        {
          'touchOffset': [5.0, 300.0],
          'progress': 0.0,
          'swipeEdge': 0,
        },
      ),
      ('commitBackGesture', null),
    ]) {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(methode, donnees),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
    }
    expect(find.byType(PageVerrou), findsOneWidget);
    await entrer(tester, 'Aminata Sawadogo', '1111');
    expect(find.text('Issa'), findsOneWidget);
  });

  testWidgets('code oublié, avec le code de secours', (tester) async {
    final secours = (await tester.runAsync(avecCodes))!;
    t.app.registre.verrouiller();
    await afficher(tester, t);
    await toucher(tester, find.text('Code oublié ?'));
    await ecrire(tester, 'secours', secours);
    await ecrire(tester, 'nouveau-code', '5555');
    await ecrire(tester, 'encore-code', '5555');
    await toucher(tester, find.text('Changer mon code'));
    expect(find.byKey(const ValueKey('code-secours')), findsOneWidget);
    await toucher(tester, find.text('C’est noté'));
    expect(find.text('Famille Sawadogo'), findsOneWidget);
    expect(find.text('Accueil'), findsOneWidget);
  });

  testWidgets('petit écran, grands caractères et contraste', (tester) async {
    await tester.runAsync(avecCodes);
    t.app.registre.verrouiller();
    await afficher(tester, t);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    petitEcran(tester);
    await tester.pumpAndSettle();
    await visiterPage(tester, 'Code oublié ?');
    await entrer(tester, 'Aminata Sawadogo', '1111');
    await toucher(tester, find.byIcon(Icons.more_horiz));
    await visiterPage(tester, 'Codes d’accès');
    await toucher(tester, find.text('Codes d’accès'));
    await visiterPage(tester, 'Boukary Sawadogo');
    await toucher(tester, find.text('Nouveau code de secours'));
    expect(tester.takeException(), isNull);
  });
}
