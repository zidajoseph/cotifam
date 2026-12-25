import 'dart:io';
import 'dart:typed_data';

import 'package:cotifam/famille/gestion_famille.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/sauvegarde/fichier_sauvegarde.dart';
import 'package:cotifam/sauvegarde/gestion_sauvegarde.dart';
import 'package:cotifam/stockage/stockage.dart';
import 'package:cotifam/stockage/stockage_sqlite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'stockage_memoire.dart';

typedef Telephone = ({
  StockageSqlite stockage,
  GestionFamille gestion,
  GestionSauvegarde sauvegarde,
});

void main() {
  sqfliteFfiInit();
  final fabrique = databaseFactoryFfiNoIsolate;
  late Directory dossier;
  late FichiersTest fichiers;
  late DateTime maintenant;
  final ouverts = <StockageSqlite>[];

  Future<Telephone> telephone(String nom) async {
    final stockage = await StockageSqlite.ouvrir(
      fabrique: fabrique,
      chemin: '${dossier.path}/$nom.db',
    );
    ouverts.add(stockage);
    final gestion = GestionFamille(stockage, horloge: () => maintenant);
    await gestion.charger();
    return (
      stockage: stockage,
      gestion: gestion,
      sauvegarde: GestionSauvegarde(
        stockage,
        gestion,
        fichiers,
        horloge: () => maintenant,
      ),
    );
  }

  Future<void> creer(Telephone t, String nom) async {
    await t.gestion.creer(
      nom: nom,
      monNom: 'Aminata',
      jeGardeLaCaisse: true,
      paliers: {'A': 10000, 'B': 5000, 'C': 2000},
    );
    await t.gestion.enregistrerMembre(
      Membre(
        id: nouvelId(),
        nom: 'Boukary',
        palier: 'B',
        numeros: const [Numero('70000004')],
      ),
    );
  }

  Future<List<String>> textes(Telephone t) async => [
    for (final e in await t.gestion.historique()) e.texte,
  ];

  setUp(() async {
    dossier = await Directory.systemTemp.createTemp('cotifam');
    fichiers = FichiersTest();
    maintenant = DateTime(2026, 12, 1, 9);
  });

  tearDown(() async {
    for (final s in ouverts) {
      await s.fermer();
    }
    ouverts.clear();
    await dossier.delete(recursive: true);
  });

  for (final motDePasse in [null, 'karité-2026']) {
    test('passer d’un téléphone à l’autre, '
        '${motDePasse == null ? 'sans' : 'avec'} mot de passe', () async {
      final ancien = await telephone('ancien');
      await creer(ancien, 'Sawadogo');
      expect(await ancien.sauvegarde.sauvegarder(motDePasse: motDePasse), true);
      final fichier = fichiers.octets!;
      expect(sauvegardeProtegee(fichier), motDePasse != null);

      final nouveau = await telephone('nouveau');
      final apercu = await nouveau.sauvegarde.lire(
        fichier,
        motDePasse: motDePasse,
      );
      expect(apercu.famille.actifs, hasLength(2));
      expect(nouveau.gestion.famille, isNull);

      await nouveau.sauvegarde.restaurer(apercu);
      expect(nouveau.gestion.famille!.nom, 'Sawadogo');
      expect(
        nouveau.gestion.famille!.membres.last.numeros.single.valeur,
        '70000004',
      );
      expect((await textes(nouveau)).skip(1), await textes(ancien));
      expect(
        (await textes(nouveau)).first,
        'Données restaurées depuis la sauvegarde du 01/12/2026 à 09:00',
      );
      expect(
        dossier.listSync().map((f) => f.path.split('/').last),
        unorderedEquals(['ancien.db', 'nouveau.db']),
      );
    });
  }

  test('un fichier protégé demande le bon mot de passe', () async {
    final t = await telephone('t');
    await creer(t, 'Sawadogo');
    await t.sauvegarde.sauvegarder(motDePasse: 'karité-2026');
    final refus = throwsA(isA<MotDePasseRefuse>());
    await expectLater(t.sauvegarde.lire(fichiers.octets!), refus);
    await expectLater(
      t.sauvegarde.lire(fichiers.octets!, motDePasse: 'autre-2026'),
      refus,
    );
  });

  test('un fichier abîmé, étranger ou trop récent est refusé', () async {
    final t = await telephone('t');
    await creer(t, 'Sawadogo');
    await t.sauvegarde.sauvegarder();
    final bon = fichiers.octets!;
    final avant = await textes(t);
    Future<void> refuse<E>(Uint8List octets) =>
        expectLater(t.sauvegarde.lire(octets), throwsA(isA<E>()));

    await refuse<SauvegardeIllisible>(Uint8List(0));
    await refuse<SauvegardeIllisible>(Uint8List.fromList(List.filled(99, 1)));
    await refuse<SauvegardeIllisible>(bon.sublist(0, bon.length ~/ 2));
    final abime = Uint8List.fromList(bon);
    for (var i = 200; i < 260; i++) {
      abime[i] ^= 0xff;
    }
    await refuse<SauvegardeIllisible>(abime);
    await refuse<SauvegardeTropRecente>(Uint8List.fromList(bon)..[7] = 2);

    // Bon emballage, mais mauvaise base à l'intérieur.
    Future<Uint8List> emballer(Uint8List base) =>
        ecrireSauvegarde(Sauvegarde(quand: maintenant, base: base));
    await refuse<SauvegardeIllisible>(
      await emballer(Uint8List.fromList(List.filled(5000, 65))),
    );
    Future<Uint8List> baseModifiee(String ordre) async {
      final chemin = '${dossier.path}/modifiee.db';
      await File(chemin).writeAsBytes(await t.stockage.exporter());
      final base = await fabrique.openDatabase(chemin);
      await base.execute(ordre);
      await base.close();
      return File(chemin).readAsBytes();
    }

    await refuse<SauvegardeTropRecente>(
      await emballer(await baseModifiee('PRAGMA user_version = 99')),
    );
    await refuse<SauvegardeIllisible>(
      await emballer(await baseModifiee('DROP TRIGGER historique_delete')),
    );

    expect(await textes(t), avant);
    expect(t.gestion.famille!.nom, 'Sawadogo');
  });

  test('un remplacement refusé laisse les données en place', () async {
    final t = await telephone('t');
    await creer(t, 'Sawadogo');
    await expectLater(
      t.stockage.remplacer(Uint8List.fromList(List.filled(5000, 65))),
      throwsA(isA<SauvegardeIllisible>()),
    );
    expect((await t.stockage.charger())!.nom, 'Sawadogo');
    expect(dossier.listSync(), hasLength(1));
  });

  test('le rappel suit les changements et le délai', () async {
    final t = await telephone('t');
    await t.gestion.creer(
      nom: 'Kaboré',
      monNom: 'Aminata',
      jeGardeLaCaisse: true,
      paliers: {'A': 10000},
    );
    Future<bool> rappel() async {
      await pumpEventQueue();
      return t.sauvegarde.aRappeler;
    }

    expect(await rappel(), false, reason: 'personne d’autre à perdre');
    await t.gestion.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Issa', palier: 'A'),
    );
    expect(await rappel(), true, reason: 'jamais sauvegardé');

    fichiers.accepte = false;
    expect(await t.sauvegarde.sauvegarder(), false);
    expect(await rappel(), true, reason: 'partage abandonné');

    fichiers.accepte = true;
    await t.sauvegarde.sauvegarder();
    maintenant = maintenant.add(const Duration(days: 30));
    expect(await rappel(), false, reason: 'rien de nouveau');

    maintenant = DateTime(2026, 12, 3);
    await t.gestion.changerPaliers({'A': 15000});
    expect(await rappel(), false, reason: 'sauvegarde récente');
    maintenant = DateTime(2026, 12, 9);
    expect(await rappel(), true, reason: 'plus de 7 jours');
  });

  test('une base de la version 1 garde ses données', () async {
    // Copie figée de la première base livrée : ne pas la modifier.
    final v1 = await fabrique.openDatabase('${dossier.path}/v1.db');
    for (final ordre in [
      'CREATE TABLE famille (id TEXT PRIMARY KEY, nom TEXT NOT NULL, '
          'moi TEXT NOT NULL)',
      'CREATE TABLE palier (famille_id TEXT NOT NULL REFERENCES famille(id), '
          'code TEXT NOT NULL, montant INTEGER NOT NULL CHECK (montant >= 0), '
          'PRIMARY KEY (famille_id, code))',
      'CREATE TABLE membre (id TEXT PRIMARY KEY, famille_id TEXT NOT NULL '
          'REFERENCES famille(id), nom TEXT NOT NULL, palier TEXT NOT NULL, '
          'admin INTEGER NOT NULL, tresorier INTEGER NOT NULL, parti_le TEXT)',
      'CREATE TABLE numero (membre_id TEXT NOT NULL REFERENCES membre(id), '
          'rang INTEGER NOT NULL, valeur TEXT NOT NULL, service TEXT, '
          'PRIMARY KEY (membre_id, valeur))',
      'CREATE TABLE historique (numero INTEGER PRIMARY KEY AUTOINCREMENT, '
          'famille_id TEXT NOT NULL REFERENCES famille(id), '
          'quand TEXT NOT NULL, auteur TEXT NOT NULL, texte TEXT NOT NULL)',
      'CREATE TRIGGER historique_update BEFORE UPDATE ON historique '
          "BEGIN SELECT RAISE(ABORT, 'historique non modifiable'); END",
      'CREATE TRIGGER historique_delete BEFORE DELETE ON historique '
          "BEGIN SELECT RAISE(ABORT, 'historique non modifiable'); END",
      "INSERT INTO famille VALUES ('f', 'Traoré', 'm')",
      "INSERT INTO palier VALUES ('f', 'A', 7500)",
      "INSERT INTO membre VALUES ('m', 'f', 'Fatou', 'A', 1, 1, NULL)",
      "INSERT INTO numero VALUES ('m', 0, '76000001', 'Orange Money')",
      'INSERT INTO historique (famille_id, quand, auteur, texte) VALUES '
          "('f', '2026-12-25T10:00:00.000Z', 'Fatou', 'Famille créée')",
      'PRAGMA user_version = 1',
    ]) {
      await v1.execute(ordre);
    }
    await v1.close();

    final t = await telephone('v1');
    final famille = t.gestion.famille!;
    expect(famille.nom, 'Traoré');
    expect(famille.paliers, {'A': 7500});
    expect(famille.membres.single.numeros.single.service, 'Orange Money');
    expect(await textes(t), ['Famille créée']);
    expect(await t.sauvegarde.sauvegarder(), true);
  });
}
