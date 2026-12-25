import 'package:cotifam/cagnottes/modeles.dart';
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
    await t.ajouter('Boukary Sawadogo', palier: 'B', numeros: ['70000004']);
    await t.ajouter('Issa Sawadogo', palier: 'B');
  });

  Future<Cagnotte> cagnotte() => t.app.cagnottes.enregistrer(
    titre: 'Baptême',
    evenementId: 'naissance',
    participation: Participation.fixe,
    montants: {'A': 2000},
    objectif: 10000,
    participants: {for (final m in t.app.registre.famille.membres) m.id},
  );

  testWidgets('une cagnotte, de la création à la clôture', (tester) async {
    await afficher(tester, t);
    await toucher(tester, find.text('Cagnottes'));
    await toucher(tester, find.text('Nouvelle cagnotte'));
    await toucher(tester, find.text('Créer la cagnotte'));
    expect(find.text('À choisir'), findsOneWidget);
    await toucher(tester, find.text('Événement'));
    await toucher(tester, find.text('Mariage').last);
    await ecrire(tester, 'titre', 'Mariage d’Issa');
    await toucher(tester, find.textContaining('personne en particulier'));
    await toucher(tester, find.text('Issa Sawadogo').last);
    await toucher(tester, find.text('Libre'));
    await toucher(tester, find.text('Le même montant pour tous').last);
    await ecrire(tester, 'montant-fixe', '3000');
    await toucher(tester, find.text('Créer la cagnotte'));

    final c = t.app.registre.donnees.cagnottes.single;
    expect(c.participants, hasLength(2), reason: 'sans la personne aidée');
    expect(find.text('Mariage d’Issa'), findsOneWidget);
    expect(find.text('Personne n’a encore participé'), findsOneWidget);

    await toucher(tester, find.text('Mariage d’Issa'));
    await toucher(tester, find.text('Enregistrer une participation'));
    await toucher(tester, find.text('De la part de'));
    await toucher(tester, find.text('Une personne hors de la famille').last);
    await ecrire(tester, 'tiers', 'Tante Awa');
    await ecrire(tester, 'montant', '5000');
    await toucher(tester, find.text('Enregistrer le paiement'));
    await toucher(tester, find.text('Partager un reçu'));
    expect(find.text('Cagnotte Mariage d’Issa'), findsOneWidget);
    await toucher(tester, find.text('Anonyme'));
    expect(find.textContaining('Tante Awa'), findsNothing);
    await toucher(tester, find.byType(BackButton));
    await toucher(tester, find.byType(BackButton));

    await toucher(tester, find.text('Partager le bilan'));
    expect(find.textContaining('Tante Awa'), findsNothing);
    await toucher(tester, find.text('Responsables'));
    expect(find.textContaining('Tante Awa'), findsOneWidget);
    await toucher(tester, find.byType(BackButton));

    await toucher(tester, find.text('Clore la cagnotte'));
    await toucher(tester, find.text('Clore la cagnotte'));
    expect(find.text('À choisir'), findsOneWidget);
    await toucher(tester, find.text('Que devient le reste ?'));
    await toucher(tester, find.text('Remis à la personne concernée').last);
    await toucher(tester, find.text('Clore la cagnotte'));
    expect(find.textContaining('remis à la personne'), findsOneWidget);
    expect(find.text('Enregistrer une participation'), findsNothing);
    expect(t.app.registre.donnees.solde(c.id), 0);

    await toucher(tester, find.text('Rouvrir la cagnotte'));
    await tester.enterText(find.byType(TextField).last, 'Oubli');
    await toucher(tester, find.text('Rouvrir'));
    expect(find.text('Enregistrer une participation'), findsOneWidget);
    expect(t.app.registre.donnees.solde(c.id), 5000);
  });

  testWidgets('un SMS peut aller à une cagnotte', (tester) async {
    await tester.runAsync(cagnotte);
    await afficher(tester, t);
    await toucher(tester, find.text('Enregistrer un paiement'));
    await toucher(tester, find.text('Remplir avec un SMS'));
    await ecrire(
      tester,
      'sms',
      'Vous avez recu 2000 FCFA du 70000004, BOUKARY SAWADOGO. ID: AB12345678',
    );
    await toucher(tester, find.text('Lire le SMS'));
    await toucher(tester, find.text('Cotisation'));
    await toucher(tester, find.text('Cagnotte Baptême').last);
    await toucher(tester, find.text('Enregistrer le paiement'));
    final d = t.app.registre.donnees;
    expect(d.solde(d.cagnottes.single.id), 2000);
    expect(d.solde(), 0);
  });

  testWidgets('ajouter et masquer un événement', (tester) async {
    await afficher(tester, t);
    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Événements'));
    await toucher(tester, find.text('Ajouter un événement'));
    await tester.enterText(find.byType(TextField).last, 'Fête des mères');
    await toucher(tester, find.text('Ajouter'));
    expect(find.text('Fête des mères'), findsOneWidget);
    await toucher(tester, find.byTooltip('Masquer Dot'));
    expect(find.byTooltip('Afficher Dot'), findsOneWidget);
  });

  testWidgets('petit écran, grands caractères et contraste', (tester) async {
    await tester.runAsync(cagnotte);
    await afficher(tester, t);
    await toucher(tester, find.text('Cagnottes'));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await toucher(tester, find.text('Baptême'));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    petitEcran(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final bouton in [
      'Enregistrer une participation',
      'Dépense',
      'Partager le bilan',
      'Modifier',
      'Clore la cagnotte',
    ]) {
      await visiterPage(tester, bouton);
    }
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Plus'));
    await visiterPage(tester, 'Événements');
  });

  testWidgets('quitter les paliers ne change pas une cagnotte par paliers', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await t.app.cagnottes.enregistrer(
        titre: 'Baptême',
        evenementId: 'naissance',
        participation: Participation.paliers,
        montants: {'A': 6000, 'B': 3000, 'C': 1000},
        participants: {for (final m in t.app.registre.famille.membres) m.id},
      );
      await t.app.cotisations.regler(
        paliers: {'A': 5000},
        premierMois: t.app.registre.famille.premierMois,
        rythme: 1,
        jourEcheance: null,
      );
    });
    final avant = t.app.registre.donnees.cagnottes.single.participants;
    await afficher(tester, t);
    await toucher(tester, find.text('Cagnottes'));
    await toucher(tester, find.text('Baptême'));
    await toucher(tester, find.text('Modifier'));
    await ecrire(tester, 'titre', 'Baptême de Fanta');
    await toucher(tester, find.text('Enregistrer'));
    final apres = t.app.registre.donnees.cagnottes.single;
    expect(apres.titre, 'Baptême de Fanta');
    expect(apres.participants, avant);
  });
}
