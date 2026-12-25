import 'dart:typed_data';

import 'package:cotifam/famille/gestion_famille.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/main.dart';
import 'package:cotifam/sauvegarde/gestion_sauvegarde.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'stockage_memoire.dart';

void main() {
  // Un appui qui tombe à côté doit faire échouer le test.
  WidgetController.hitTestWarningShouldBeFatal = true;

  late StockageMemoire stockage;
  late GestionFamille gestion;
  late FichiersTest fichiers;
  late GestionSauvegarde sauvegarde;

  setUp(() {
    stockage = StockageMemoire();
    gestion = GestionFamille(stockage);
    fichiers = FichiersTest();
    sauvegarde = GestionSauvegarde(stockage, gestion, fichiers);
  });

  Future<void> avecFamille() async {
    await gestion.creer(
      nom: 'Sawadogo',
      monNom: 'Aminata Sawadogo',
      jeGardeLaCaisse: true,
      paliers: {'A': 10000, 'B': 5000, 'C': 2000},
    );
    await gestion.enregistrerMembre(
      Membre(
        id: nouvelId(),
        nom: 'Boukary Sawadogo',
        palier: 'B',
        numeros: const [Numero('70000004')],
      ),
    );
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  testWidgets('créer la famille puis ajouter un membre', (tester) async {
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );
    await toucher(tester, find.text('Créer ma famille'));

    // Sans nom, rien n'est créé.
    await toucher(tester, find.text('Créer la famille'));
    expect(find.text('À remplir'), findsNWidgets(2));
    expect(stockage.famille, isNull);

    await tester.enterText(find.byKey(const ValueKey('nom-famille')), 'Kaboré');
    await tester.enterText(find.byKey(const ValueKey('mon-nom')), 'Rasmata');
    // Un seul montant est proposé d'abord, les paliers sont une option.
    expect(find.byKey(const ValueKey('palier-A')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('cotisation')), '7500');
    expect(find.text('7\u00a0500'), findsOneWidget);
    await toucher(tester, find.text('Créer la famille'));
    expect(find.text('Famille Kaboré'), findsOneWidget);
    expect(find.text('Numéro à ajouter'), findsOneWidget);
    expect(stockage.famille!.paliers, {'A': 7500});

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
    expect(find.text('70\u00a000\u00a000\u00a002'), findsOneWidget);
  });

  testWidgets('choisir un service de dépôt et lire l’historique', (
    tester,
  ) async {
    await avecFamille();
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );

    await toucher(tester, find.text('Aminata Sawadogo'));
    await tester.enterText(find.byKey(const ValueKey('numero')), '76000001');
    await toucher(tester, find.text('Ajouter'));
    await toucher(tester, find.text('Non'));
    await toucher(tester, find.text('Orange Money').last);
    await toucher(tester, find.text('Enregistrer'));
    expect(
      stockage.famille!.membres.first.numeros.single.service,
      'Orange Money',
    );

    await toucher(tester, find.byType(PopupMenuButton<Widget>));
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
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );
    await toucher(tester, find.text('Créer ma famille'));
    await tester.enterText(find.byKey(const ValueKey('nom-famille')), 'Kaboré');
    await tester.enterText(find.byKey(const ValueKey('mon-nom')), 'Rasmata');
    await toucher(tester, find.text('Cotisation par paliers'));
    expect(find.byKey(const ValueKey('cotisation')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('palier-B')), '');
    await toucher(tester, find.text('Créer la famille'));
    expect(stockage.famille, isNull);
    await tester.enterText(find.byKey(const ValueKey('palier-B')), '6000');
    await toucher(tester, find.text('Créer la famille'));
    expect(stockage.famille!.paliers, {'A': 10000, 'B': 6000, 'C': 2000});

    await toucher(tester, find.byType(PopupMenuButton<Widget>));
    await toucher(tester, find.text('Cotisation'));
    await toucher(tester, find.text('Cotisation par paliers'));
    await toucher(tester, find.text('Enregistrer'));
    expect(stockage.famille!.paliers, {'A': 10000});
  });

  testWidgets('retirer un membre demande confirmation', (tester) async {
    await avecFamille();
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );

    await toucher(tester, find.text('Boukary Sawadogo'));
    await toucher(tester, find.text('Retirer de la famille'));
    await toucher(tester, find.text('Annuler'));
    expect(stockage.famille!.actifs, hasLength(2));

    await toucher(tester, find.text('Retirer de la famille'));
    await toucher(tester, find.text('Retirer'));
    expect(find.text('1 membre'), findsOneWidget);
  });

  testWidgets('une panne du stockage ne change rien et prévient', (
    tester,
  ) async {
    await avecFamille();
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );

    await toucher(tester, find.text('Boukary Sawadogo'));
    await tester.enterText(find.byKey(const ValueKey('nom')), 'Autre nom');
    stockage.enPanne = true;
    await toucher(tester, find.text('Enregistrer'));
    expect(find.textContaining('a échoué'), findsOneWidget);
    expect(gestion.famille!.membres.last.nom, 'Boukary Sawadogo');
  });

  testWidgets('sauvegarder, puis restaurer sur un téléphone vide', (
    tester,
  ) async {
    await avecFamille();
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );
    await toucher(tester, find.text('Aucune sauvegarde pour le moment'));

    // Menu de partage fermé : rien n'est compté comme sauvegardé.
    fichiers.accepte = false;
    await toucher(tester, find.text('Sauvegarder'));
    expect(find.textContaining('Aucune sauvegarde faite'), findsOneWidget);
    expect(sauvegarde.derniere, isNull);

    fichiers.accepte = true;
    await toucher(tester, find.text('Sauvegarder'));
    expect(fichiers.nom, matches(r'^cotifam-\d{4}-\d\d-\d\d\.cotifam$'));
    await toucher(tester, find.byType(BackButton));
    expect(find.textContaining('sauvegarde'), findsNothing);

    final neuf = StockageMemoire()..copies.addAll(stockage.copies);
    final autre = GestionFamille(neuf);
    await tester.pumpWidget(
      CotifamApp(
        key: UniqueKey(),
        gestion: autre,
        sauvegarde: GestionSauvegarde(neuf, autre, fichiers),
      ),
    );
    await toucher(tester, find.text('Restaurer une sauvegarde'));
    expect(find.text('2 membres'), findsOneWidget);
    expect(neuf.famille, isNull);
    await toucher(tester, find.text('Restaurer cette famille'));
    expect(find.text('Famille Sawadogo'), findsOneWidget);
    expect(neuf.entrees.last.texte, startsWith('Données restaurées'));
  });

  testWidgets('un mauvais fichier est refusé sans rien changer', (
    tester,
  ) async {
    await avecFamille();
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );
    await toucher(tester, find.byType(PopupMenuButton<Widget>));
    await toucher(tester, find.text('Sauvegarde'));
    fichiers.octets = Uint8List.fromList(List.filled(200, 7));
    await toucher(tester, find.text('Restaurer une sauvegarde'));
    expect(find.textContaining('n’est pas une sauvegarde'), findsOneWidget);
    expect(gestion.famille!.nom, 'Sawadogo');
  });

  testWidgets('le mot de passe doit être assez long et confirmé', (
    tester,
  ) async {
    await avecFamille();
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );
    await toucher(tester, find.text('Aucune sauvegarde pour le moment'));
    await toucher(tester, find.byType(SwitchListTile));
    await tester.enterText(find.byKey(const ValueKey('mot-de-passe')), 'court');
    await toucher(tester, find.text('Sauvegarder'));
    expect(find.text('Il faut au moins 8 caractères'), findsOneWidget);
    expect(find.text('Les deux mots de passe sont différents'), findsOneWidget);
    expect(fichiers.octets, isNull);
  });

  testWidgets('petit écran et grands caractères ne débordent pas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Créer ma famille'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await avecFamille();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Aucune sauvegarde pour le moment'));
    await toucher(tester, find.byType(SwitchListTile));
    expect(tester.takeException(), isNull);
    await toucher(tester, find.byType(BackButton));
    await tester.scrollUntilVisible(find.text('Aminata Sawadogo'), 100);
    // Au-dessus du bouton d'ajout, qui cache le bas de la liste.
    await tester.drag(find.byType(ListView), const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aminata Sawadogo'));
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('les textes restent lisibles', (tester) async {
    await tester.pumpWidget(
      CotifamApp(gestion: gestion, sauvegarde: sauvegarde),
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await avecFamille();
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });
}
