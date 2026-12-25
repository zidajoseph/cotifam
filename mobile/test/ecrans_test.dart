import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'outils.dart';

void main() {
  // Un appui qui tombe à côté doit faire échouer le test.
  WidgetController.hitTestWarningShouldBeFatal = true;

  late Telephone t;
  setUp(() async {
    final dossier = await dossierTemporaire();
    t = await Telephone.ouvrir(chemin: '${dossier.path}/cotifam.db');
  });

  Famille famille() => t.app.registre.famille;

  Future<void> afficher(WidgetTester tester) async {
    await tester.pumpWidget(CotifamApp(key: UniqueKey(), app: t.app));
    await tester.pumpAndSettle();
  }

  Future<void> avecFamille(WidgetTester tester) => tester.runAsync(() async {
    await t.creer();
    await t.ajouter('Boukary Sawadogo', palier: 'B', numeros: ['70000004']);
  });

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
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await attendre(tester);
  }

  Future<void> ecrire(WidgetTester tester, String champ, String texte) =>
      tester.enterText(find.byKey(ValueKey(champ)), texte);

  testWidgets('créer la famille puis ajouter un membre', (tester) async {
    await afficher(tester);
    await toucher(tester, find.text('Créer ma famille'));

    // Sans nom, rien n'est créé.
    await toucher(tester, find.text('Créer la famille'));
    expect(find.text('À remplir'), findsNWidgets(2));
    expect(t.app.registre.donneesOuNul, isNull);

    await tester.enterText(find.byKey(const ValueKey('nom-famille')), 'Kaboré');
    await tester.enterText(find.byKey(const ValueKey('mon-nom')), 'Rasmata');
    // Un seul montant est proposé d'abord, les paliers sont une option.
    expect(find.byKey(const ValueKey('palier-A')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('cotisation')), '7500');
    expect(find.text('7\u00a0500'), findsOneWidget);
    await toucher(tester, find.text('Créer la famille'));
    expect(find.text('Famille Kaboré'), findsOneWidget);
    await toucher(tester, find.text('Membres'));
    expect(find.text('Numéro à ajouter'), findsOneWidget);
    expect(famille().paliers, {'A': 7500});

    await toucher(tester, find.text('Ajouter un membre'));
    expect(find.text('Palier'), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('nom')), 'Issa');
    await tester.enterText(find.byKey(const ValueKey('numero')), '7000');
    await toucher(tester, find.text('Ajouter à la famille'));
    expect(find.textContaining('Numéro incomplet'), findsOneWidget);

    // Le numéro est gardé même sans toucher « Ajouter ».
    await tester.enterText(
      find.byKey(const ValueKey('numero')),
      '+226 70 00 00 02',
    );
    await toucher(tester, find.text('Ajouter à la famille'));
    expect(find.text('2 membres'), findsOneWidget);
    await toucher(tester, find.text('Issa'));
    expect(find.text('70\u00a000\u00a000\u00a002'), findsOneWidget);
  });

  testWidgets('choisir un service de dépôt et lire l’historique', (
    tester,
  ) async {
    await avecFamille(tester);
    await afficher(tester);
    await toucher(tester, find.text('Membres'));
    await toucher(tester, find.text('Aminata Sawadogo'));
    await toucher(tester, find.text('Modifier la fiche'));
    await tester.enterText(find.byKey(const ValueKey('numero')), '76000001');
    await toucher(tester, find.text('Ajouter'));
    await toucher(tester, find.text('Non'));
    await toucher(tester, find.text('Orange Money').last);
    await toucher(tester, find.text('Enregistrer'));
    expect(famille().membres.first.numeros.single.service, 'Orange Money');

    await toucher(tester, find.byType(BackButton));
    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Historique'));
    expect(
      find.text(
        'Numéro de dépôt ajouté : Orange Money 76\u00a000\u00a000\u00a001',
      ),
      findsOneWidget,
    );
  });

  testWidgets('choisir les paliers à la création, puis les quitter', (
    tester,
  ) async {
    await afficher(tester);
    await toucher(tester, find.text('Créer ma famille'));
    await tester.enterText(find.byKey(const ValueKey('nom-famille')), 'Kaboré');
    await tester.enterText(find.byKey(const ValueKey('mon-nom')), 'Rasmata');
    await toucher(tester, find.text('Cotisation par paliers'));
    expect(find.byKey(const ValueKey('cotisation')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('palier-B')), '');
    await toucher(tester, find.text('Créer la famille'));
    expect(t.app.registre.donneesOuNul, isNull);
    await tester.enterText(find.byKey(const ValueKey('palier-B')), '6000');
    await toucher(tester, find.text('Créer la famille'));
    expect(famille().paliers, {'A': 10000, 'B': 6000, 'C': 2000});

    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Cotisation'));
    await toucher(tester, find.text('Cotisation par paliers'));
    await toucher(tester, find.text('Enregistrer'));
    expect(famille().paliers, {'A': 10000});
  });

  testWidgets('retirer un membre demande confirmation', (tester) async {
    await avecFamille(tester);
    await afficher(tester);
    await toucher(tester, find.text('Membres'));
    await toucher(tester, find.text('Boukary Sawadogo'));
    await toucher(tester, find.text('Modifier la fiche'));
    await toucher(tester, find.text('Retirer de la famille'));
    await toucher(tester, find.text('Annuler'));
    expect(famille().actifs, hasLength(2));

    await toucher(tester, find.text('Retirer de la famille'));
    await toucher(tester, find.text('Retirer'));
    expect(find.text('1 membre'), findsOneWidget);
  });

  testWidgets('une panne du stockage ne change rien et prévient', (
    tester,
  ) async {
    await avecFamille(tester);
    await afficher(tester);
    await toucher(tester, find.text('Membres'));
    await toucher(tester, find.text('Boukary Sawadogo'));
    await toucher(tester, find.text('Modifier la fiche'));
    await tester.enterText(find.byKey(const ValueKey('nom')), 'Autre nom');
    await tester.runAsync(t.casserLaBase);
    await toucher(tester, find.text('Enregistrer'));
    expect(find.textContaining('a échoué'), findsOneWidget);
    expect(famille().membres.last.nom, 'Boukary Sawadogo');
  });

  testWidgets('sauvegarder, puis restaurer sur un téléphone vide', (
    tester,
  ) async {
    await avecFamille(tester);
    await afficher(tester);
    await toucher(tester, find.text('Aucune sauvegarde pour le moment'));

    // Menu de partage fermé : rien n'est compté comme sauvegardé.
    t.fichiers.accepte = false;
    await toucher(tester, find.text('Sauvegarder'));
    expect(find.textContaining('Aucune sauvegarde faite'), findsOneWidget);
    expect(t.app.sauvegarde.derniere, isNull);

    t.fichiers.accepte = true;
    await toucher(tester, find.text('Sauvegarder'));
    expect(t.fichiers.nom, matches(r'^cotifam-\d{4}-\d\d-\d\d\.cotifam$'));
    await toucher(tester, find.byType(BackButton));
    expect(find.textContaining('sauvegarde'), findsNothing);

    final ancien = t;
    t = (await tester.runAsync(() async {
      final dossier = await dossierTemporaire();
      return Telephone.ouvrir(
        chemin: '${dossier.path}/neuf.db',
        fichiers: ancien.fichiers,
      );
    }))!;
    await afficher(tester);
    await toucher(tester, find.text('Restaurer une sauvegarde'));
    expect(find.text('2 membres'), findsOneWidget);
    expect(t.app.registre.donneesOuNul, isNull);
    await toucher(tester, find.text('Restaurer cette famille'));
    expect(find.text('Famille Sawadogo'), findsOneWidget);
    final textes = await tester.runAsync(t.textes);
    expect(textes!.first, startsWith('Données restaurées'));
  });

  testWidgets('un mauvais fichier est refusé sans rien changer', (
    tester,
  ) async {
    await avecFamille(tester);
    await afficher(tester);
    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Sauvegarde'));
    t.fichiers.octets = Uint8List.fromList(List.filled(200, 7));
    await toucher(tester, find.text('Restaurer une sauvegarde'));
    expect(find.textContaining('n’est pas une sauvegarde'), findsOneWidget);
    expect(famille().nom, 'Sawadogo');
  });

  testWidgets('le mot de passe doit être assez long et confirmé', (
    tester,
  ) async {
    await avecFamille(tester);
    await afficher(tester);
    await toucher(tester, find.text('Aucune sauvegarde pour le moment'));
    await toucher(tester, find.byType(SwitchListTile));
    await tester.enterText(find.byKey(const ValueKey('mot-de-passe')), 'court');
    await toucher(tester, find.text('Sauvegarder'));
    expect(find.text('Il faut au moins 8 caractères'), findsOneWidget);
    expect(find.text('Les deux mots de passe sont différents'), findsOneWidget);
    expect(t.fichiers.octets, isNull);
  });

  testWidgets('petit écran et grands caractères ne débordent pas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await afficher(tester);
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Créer ma famille'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await avecFamille(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Aucune sauvegarde pour le moment'));
    await toucher(tester, find.byType(SwitchListTile));
    expect(tester.takeException(), isNull);
    await toucher(tester, find.byType(BackButton));
    // Chaque écran, sur le plus petit téléphone et le plus gros texte.
    Future<void> visiter(String bouton) async {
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

    for (final bouton in [
      'Enregistrer un paiement',
      'Dépense',
      'Déplacer de l’argent',
      'Solde de départ',
    ]) {
      await visiter(bouton);
    }
    await tester.tap(find.text('Membres'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Aminata Sawadogo'), 80);
    // Au-dessus du bouton d'ajout, qui cache le bas de la liste.
    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aminata Sawadogo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final bouton in [
      'Dispenser de cotisation',
      'Situation avant Cotifam',
      'Modifier la fiche',
    ]) {
      await visiter(bouton);
    }
  });

  testWidgets('les textes restent lisibles', (tester) async {
    await afficher(tester);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await avecFamille(tester);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('payer avec un SMS, puis partager le reçu', (tester) async {
    await avecFamille(tester);
    await tester.runAsync(
      () => t.app.famille.enregistrerMembre(
        t
            .membre('Aminata Sawadogo')
            .copie(
              numeros: const [Numero('76000001', service: 'Orange Money')],
            ),
      ),
    );
    await afficher(tester);
    await toucher(tester, find.text('Enregistrer un paiement'));
    await toucher(tester, find.text('Remplir avec un SMS'));
    await ecrire(tester, 'sms', 'Bonjour');
    await toucher(tester, find.text('Lire le SMS'));
    expect(find.textContaining('pas de montant reçu'), findsOneWidget);

    // SMS inventé, envoyé depuis un numéro inconnu.
    const sms =
        'Vous avez recu 5000 FCFA de RAMATA K, numero 71000009, le '
        '04/12/2026. Reference: EX261204.0942.A1';
    await ecrire(tester, 'sms', sms);
    await toucher(tester, find.text('Lire le SMS'));
    expect(find.textContaining('lié à aucun membre'), findsOneWidget);
    await toucher(tester, find.text('Enregistrer le paiement'));
    expect(find.text('À choisir'), findsOneWidget);
    await toucher(tester, find.text('Membre'));
    await toucher(tester, find.text('Boukary Sawadogo').last);
    expect(find.textContaining('Retenir le 71'), findsOneWidget);
    await toucher(tester, find.text('Enregistrer le paiement'));

    expect(find.text('Partager un reçu'), findsOneWidget);
    final o = t.app.registre.donnees.actives.single;
    expect(o.montant, 5000);
    expect(o.numero, '76000001');
    expect(o.reference, 'EX261204.0942.A1');
    expect(o.date, DateTime.utc(2026, 12, 4));
    expect(t.membre('Boukary Sawadogo').numeros, hasLength(2));

    await toucher(tester, find.text('Partager un reçu'));
    expect(find.text('décembre 2026'), findsOneWidget);
    await toucher(tester, find.text('Partager l’image'));
    expect(t.fichiers.nom, 'recu-cotifam.png');
    expect(t.fichiers.octets!.sublist(1, 4), 'PNG'.codeUnits);

    // Le reçu anonyme ne donne ni le nom, ni le montant.
    await toucher(tester, find.text('Anonyme'));
    expect(find.text('Boukary Sawadogo'), findsNothing);
    expect(find.text(afficherMontant(5000)), findsNothing);
    expect(find.textContaining('1 membre sur 2 est à jour'), findsOneWidget);

    // Le même SMS une seconde fois.
    await toucher(tester, find.byType(BackButton));
    await toucher(tester, find.byType(BackButton));
    expect(find.text('1 sur 2 à jour'), findsOneWidget);
    await toucher(tester, find.text('Enregistrer un paiement'));
    await toucher(tester, find.text('Remplir avec un SMS'));
    await ecrire(tester, 'sms', sms);
    await toucher(tester, find.text('Lire le SMS'));
    expect(find.textContaining('déjà été enregistré'), findsOneWidget);
  });

  testWidgets('une dépense trop grande demande confirmation', (tester) async {
    await avecFamille(tester);
    await tester.runAsync(
      () => t.app.caisse.noterSoldeDepart(
        montant: 10000,
        date: DateTime.utc(2026, 12),
      ),
    );
    await afficher(tester);
    expect(find.text(afficherMontant(10000)), findsWidgets);
    await toucher(tester, find.text('Dépense'));
    await ecrire(tester, 'montant', '12000');
    await ecrire(tester, 'motif', 'Chaises');
    await toucher(tester, find.text('Enregistrer la dépense'));
    expect(find.text('Pas assez d’argent'), findsOneWidget);
    await toucher(tester, find.text('Annuler'));
    expect(t.app.registre.donnees.actives, hasLength(1));

    await ecrire(tester, 'montant', '4000');
    await ecrire(tester, 'frais', '100');
    await toucher(tester, find.text('Enregistrer la dépense'));
    expect(find.text(afficherMontant(5900)), findsWidgets);

    // Corriger reprend les valeurs et compte l'argent rendu.
    await toucher(tester, find.text('Chaises'));
    await toucher(tester, find.text('Corriger'));
    await ecrire(tester, 'montant', '9900');
    await ecrire(tester, 'motif-correction', 'Facture relue');
    await toucher(tester, find.text('Corriger').last);
    expect(find.textContaining('Facture relue'), findsOneWidget);
    expect(t.app.registre.donnees.solde(), 0);

    await toucher(tester, find.text('Voir l’opération corrigée'));
    await toucher(tester, find.text('Annuler cette opération'));
    await toucher(tester, find.text('Annuler l’opération'));
    expect(find.text('À remplir'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Remboursé');
    await toucher(tester, find.text('Annuler l’opération'));
    expect(find.textContaining('Remboursé'), findsOneWidget);
    expect(t.app.registre.donnees.solde(), 10000);
  });

  testWidgets('dispenser un membre, puis lever la dispense', (tester) async {
    await avecFamille(tester);
    await afficher(tester);
    await toucher(tester, find.text('Membres'));
    await toucher(tester, find.text('Reste à payer (2)'));
    await toucher(tester, find.text('Boukary Sawadogo'));
    await toucher(tester, find.text('Dispenser de cotisation'));
    await ecrire(tester, 'motif', 'Études');
    await toucher(tester, find.text('Dispenser'));
    expect(find.textContaining('décembre 2026 : Études'), findsOneWidget);
    await toucher(tester, find.byType(BackButton));
    expect(find.text('Reste à payer (1)'), findsOneWidget);
    await toucher(tester, find.text('Tous'));
    await toucher(tester, find.text('Boukary Sawadogo'));
    await toucher(tester, find.text('Lever la dispense'));
    expect(find.text('${afficherMontant(5000)} à payer'), findsOneWidget);
  });
}
