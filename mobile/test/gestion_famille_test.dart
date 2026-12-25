import 'dart:io';

import 'package:cotifam/famille/gestion_famille.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/stockage/stockage_sqlite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Ces tests utilisent une vraie base SQLite, dans un dossier temporaire.
void main() {
  sqfliteFfiInit();
  late Directory dossier;
  late StockageSqlite stockage;
  late GestionFamille gestion;

  Future<void> ouvrir() async {
    stockage = await StockageSqlite.ouvrir(
      fabrique: databaseFactoryFfiNoIsolate,
      chemin: '${dossier.path}/cotifam.db',
    );
    gestion = GestionFamille(stockage);
    await gestion.charger();
  }

  Future<void> redemarrer() async {
    await stockage.fermer();
    await ouvrir();
  }

  Future<List<String>> textes() async => [
    for (final e in await gestion.historique()) e.texte,
  ];

  Membre membre(String nom) =>
      gestion.famille!.membres.firstWhere((m) => m.nom == nom);

  setUp(() async {
    dossier = await Directory.systemTemp.createTemp('cotifam');
    await ouvrir();
  });

  tearDown(() async {
    await stockage.fermer();
    await dossier.delete(recursive: true);
  });

  Future<void> creer() => gestion.creer(
    nom: ' Sawadogo ',
    monNom: 'Aminata  Sawadogo',
    jeGardeLaCaisse: true,
    paliers: {'A': 10000, 'B': 5000, 'C': 2000},
  );

  test('la famille est retrouvée après un redémarrage', () async {
    expect(gestion.famille, isNull);
    await creer();
    await gestion.enregistrerMembre(
      Membre(
        id: nouvelId(),
        nom: 'Boukary',
        palier: 'B',
        numeros: const [Numero('70000004'), Numero('65000004')],
      ),
    );
    await redemarrer();

    final famille = gestion.famille!;
    expect(famille.nom, 'Sawadogo');
    expect(famille.paliers, {'A': 10000, 'B': 5000, 'C': 2000});
    expect(membre('Aminata Sawadogo').id, famille.moi);
    expect(membre('Aminata Sawadogo').admin, isTrue);
    expect(membre('Boukary').numeros.map((n) => n.valeur), [
      '70000004',
      '65000004',
    ]);
  });

  test('une seule personne garde la caisse', () async {
    await creer();
    await gestion.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Issa', palier: 'A', tresorier: true),
    );
    await redemarrer();

    expect(membre('Issa').tresorier, isTrue);
    expect(membre('Aminata Sawadogo').tresorier, isFalse);
    expect(await textes(), contains('Caisse confiée à Issa'));
  });

  test('les numéros de dépôt laissent une trace', () async {
    await creer();
    final moi = membre('Aminata Sawadogo');
    await gestion.enregistrerMembre(
      moi.copie(numeros: const [Numero('76000001', service: 'Orange Money')]),
    );
    await gestion.enregistrerMembre(moi.copie(numeros: const []));

    expect((await textes()).take(2), [
      'Numéro de dépôt retiré : Orange Money 76\u00a000\u00a000\u00a001',
      'Numéro de dépôt ajouté : Orange Money 76\u00a000\u00a000\u00a001',
    ]);
  });

  test('un membre parti disparaît de la liste mais reste en base', () async {
    await creer();
    await gestion.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Salif', palier: 'C'),
    );
    await gestion.faireQuitter(membre('Salif'));
    await redemarrer();

    expect(gestion.famille!.actifs.map((m) => m.nom), ['Aminata Sawadogo']);
    expect(membre('Salif').actif, isFalse);
    expect((await textes()).first, 'Salif quitte la famille');
  });

  test('les règles de la famille sont respectées', () async {
    await creer();
    final moi = membre('Aminata Sawadogo');
    await gestion.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Issa', palier: 'A', tresorier: true),
    );
    final avant = await textes();

    final regle = throwsA(isA<RegleFamille>());
    await expectLater(
      gestion.enregistrerMembre(moi.copie(admin: false)),
      regle,
    );
    await expectLater(gestion.enregistrerMembre(moi.copie(nom: ' ')), regle);
    await expectLater(gestion.faireQuitter(membre('Issa')), regle);
    await expectLater(gestion.faireQuitter(moi), regle);
    await expectLater(creer(), regle);
    expect(await textes(), avant);
  });

  test('un enregistrement sans changement n’ajoute rien', () async {
    await creer();
    final avant = await textes();
    await gestion.enregistrerMembre(membre('Aminata Sawadogo'));
    expect(await textes(), avant);
  });

  test('changer un palier est noté dans l’historique', () async {
    await creer();
    await gestion.changerPaliers({'A': 15000, 'B': 5000, 'C': 2000});
    await redemarrer();

    expect(gestion.famille!.paliers['A'], 15000);
    expect(
      (await textes()).first,
      'Palier A : 10\u00a0000\u00a0F devient 15\u00a0000\u00a0F',
    );
  });

  test('passer d’un montant unique aux paliers, et revenir', () async {
    await gestion.creer(
      nom: 'Kaboré',
      monNom: 'Rasmata',
      jeGardeLaCaisse: false,
      paliers: {'A': 5000},
    );
    expect(gestion.famille!.parPaliers, isFalse);
    expect(
      (await textes()).first,
      'Cotisation mensuelle : 5\u00a0000\u00a0F pour tous',
    );

    await gestion.changerPaliers({'A': 5000, 'B': 3000, 'C': 1000});
    await gestion.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Issa', palier: 'C'),
    );
    await redemarrer();
    expect(gestion.famille!.parPaliers, isTrue);
    expect(membre('Rasmata').palier, 'A');
    expect((await textes()).first, 'Issa rejoint la famille, palier C');

    await gestion.changerPaliers({'A': 4000});
    await redemarrer();
    expect(gestion.famille!.paliers, {'A': 4000});
    expect(membre('Issa').palier, 'A');
    await gestion.changerPaliers({'A': 6000});
    expect(
      (await textes()).first,
      'Cotisation mensuelle : 4\u00a0000\u00a0F devient 6\u00a0000\u00a0F',
    );
  });

  test('la base refuse de modifier ou d’effacer l’historique', () async {
    await creer();
    await stockage.fermer();
    final base = await databaseFactoryFfiNoIsolate.openDatabase(
      '${dossier.path}/cotifam.db',
    );
    await expectLater(base.delete('historique'), throwsException);
    await expectLater(
      base.update('historique', {'texte': 'autre'}),
      throwsException,
    );
    await base.close();
    await ouvrir();
    expect(await textes(), hasLength(3));
  });
}
