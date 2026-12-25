import 'package:cotifam/famille/gestion_famille.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'stockage_memoire.dart';

void main() {
  late StockageMemoire stockage;
  late GestionFamille gestion;

  setUp(() {
    stockage = StockageMemoire();
    gestion = GestionFamille(stockage);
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
    await tester.pumpWidget(CotifamApp(gestion: gestion));
    await toucher(tester, find.text('Créer ma famille'));

    // Sans nom, rien n'est créé.
    await toucher(tester, find.text('Créer la famille'));
    expect(find.text('À remplir'), findsNWidgets(2));
    expect(stockage.famille, isNull);

    await tester.enterText(find.byKey(const ValueKey('nom-famille')), 'Kaboré');
    await tester.enterText(find.byKey(const ValueKey('mon-nom')), 'Rasmata');
    await toucher(tester, find.text('Créer la famille'));
    expect(find.text('Famille Kaboré'), findsOneWidget);
    expect(find.text('Numéro à ajouter'), findsOneWidget);

    await toucher(tester, find.text('Ajouter un membre'));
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
    await tester.pumpWidget(CotifamApp(gestion: gestion));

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

  testWidgets('retirer un membre demande confirmation', (tester) async {
    await avecFamille();
    await tester.pumpWidget(CotifamApp(gestion: gestion));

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
    await tester.pumpWidget(CotifamApp(gestion: gestion));

    await toucher(tester, find.text('Boukary Sawadogo'));
    await tester.enterText(find.byKey(const ValueKey('nom')), 'Autre nom');
    stockage.enPanne = true;
    await toucher(tester, find.text('Enregistrer'));
    expect(find.textContaining('a échoué'), findsOneWidget);
    expect(gestion.famille!.membres.last.nom, 'Boukary Sawadogo');
  });

  testWidgets('petit écran et grands caractères ne débordent pas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(CotifamApp(gestion: gestion));
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Créer ma famille'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await avecFamille();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Aminata Sawadogo'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('les textes restent lisibles', (tester) async {
    await tester.pumpWidget(CotifamApp(gestion: gestion));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await avecFamille();
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });
}
