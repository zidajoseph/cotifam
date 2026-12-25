import 'dart:io';
import 'dart:typed_data';

import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/sauvegarde/fichier_sauvegarde.dart';
import 'package:cotifam/stockage/stockage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'outils.dart';

void main() {
  final fabrique = databaseFactoryFfiNoIsolate;
  late Directory dossier;
  late ExterieurTest exterieur;

  Future<Telephone> telephone(String nom) => Telephone.ouvrir(
    chemin: '${dossier.path}/$nom.db',
    exterieur: exterieur,
    maintenant: DateTime(2026, 12, 1, 9),
  );

  Future<void> creer(Telephone t, String nom) async {
    await t.app.famille.creer(
      nom: nom,
      monNom: 'Aminata',
      jeGardeLaCaisse: true,
      paliers: {'A': 10000, 'B': 5000, 'C': 2000},
    );
    await t.app.famille.enregistrerMembre(
      Membre(
        id: nouvelId(),
        nom: 'Boukary',
        palier: 'B',
        numeros: const [Numero('70000004')],
      ),
    );
  }

  Future<List<String>> textes(Telephone t) => t.textes();

  setUp(() async {
    dossier = await dossierTemporaire();
    exterieur = ExterieurTest();
  });

  for (final motDePasse in [null, 'karité-2026']) {
    test('passer d’un téléphone à l’autre, '
        '${motDePasse == null ? 'sans' : 'avec'} mot de passe', () async {
      final ancien = await telephone('ancien');
      await creer(ancien, 'Sawadogo');
      expect(
        await ancien.app.sauvegarde.sauvegarder(motDePasse: motDePasse),
        true,
      );
      final fichier = exterieur.octets!;
      expect(sauvegardeProtegee(fichier), motDePasse != null);

      final nouveau = await telephone('nouveau');
      final apercu = await nouveau.app.sauvegarde.lire(
        fichier,
        motDePasse: motDePasse,
      );
      expect(apercu.famille.actifs, hasLength(2));
      expect(nouveau.app.registre.donneesOuNul, isNull);

      await nouveau.app.sauvegarde.restaurer(apercu);
      expect(nouveau.app.registre.famille.nom, 'Sawadogo');
      expect(
        nouveau.app.registre.famille.membres.last.numeros.single.valeur,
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
    await t.app.sauvegarde.sauvegarder(motDePasse: 'karité-2026');
    final refus = throwsA(isA<MotDePasseRefuse>());
    await expectLater(t.app.sauvegarde.lire(exterieur.octets!), refus);
    await expectLater(
      t.app.sauvegarde.lire(exterieur.octets!, motDePasse: 'autre-2026'),
      refus,
    );
  });

  test('un fichier abîmé, étranger ou trop récent est refusé', () async {
    final t = await telephone('t');
    await creer(t, 'Sawadogo');
    await t.app.sauvegarde.sauvegarder();
    final bon = exterieur.octets!;
    final avant = await textes(t);
    Future<void> refuse<E>(Uint8List octets) =>
        expectLater(t.app.sauvegarde.lire(octets), throwsA(isA<E>()));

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
        ecrireSauvegarde(Sauvegarde(quand: DateTime(2026, 12, 1), base: base));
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
    expect(t.app.registre.famille.nom, 'Sawadogo');
  });

  test('un remplacement refusé laisse les données en place', () async {
    final t = await telephone('t');
    await creer(t, 'Sawadogo');
    await expectLater(
      t.stockage.remplacer(Uint8List.fromList(List.filled(5000, 65))),
      throwsA(isA<SauvegardeIllisible>()),
    );
    expect((await t.stockage.charger())!.famille.nom, 'Sawadogo');
    expect(dossier.listSync(), hasLength(1));
  });

  test('le rappel suit les changements et le délai', () async {
    final t = await telephone('t');
    await t.app.famille.creer(
      nom: 'Kaboré',
      monNom: 'Aminata',
      jeGardeLaCaisse: true,
      paliers: {'A': 10000},
    );
    Future<bool> rappel() async {
      await pumpEventQueue();
      return t.app.sauvegarde.aRappeler;
    }

    expect(await rappel(), false, reason: 'personne d’autre à perdre');
    await t.app.famille.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Issa', palier: 'A'),
    );
    expect(await rappel(), true, reason: 'jamais sauvegardé');

    exterieur.accepte = false;
    expect(await t.app.sauvegarde.sauvegarder(), false);
    expect(await rappel(), true, reason: 'partage abandonné');

    exterieur.accepte = true;
    await t.app.sauvegarde.sauvegarder();
    t.maintenant = t.maintenant.add(const Duration(days: 30));
    expect(await rappel(), false, reason: 'rien de nouveau');

    t.maintenant = DateTime(2026, 12, 3);
    await t.app.cotisations.regler(
      paliers: {'A': 15000},
      premierMois: t.app.registre.famille.premierMois,
      rythme: 1,
      jourEcheance: null,
    );
    expect(await rappel(), false, reason: 'sauvegarde récente');
    t.maintenant = DateTime(2026, 12, 9);
    expect(await rappel(), true, reason: 'plus de 7 jours');
  });

  for (final version in [1, 2]) {
    test('une base de la version $version garde ses données', () async {
      // Copie figée des bases livrées : ne pas la modifier.
      final ancienne = await fabrique.openDatabase('${dossier.path}/v.db');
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
        if (version == 2) ...[
          'CREATE TABLE sauvegarde (famille_id TEXT PRIMARY KEY '
              'REFERENCES famille(id), quand TEXT NOT NULL, '
              'historique_numero INTEGER NOT NULL)',
          "INSERT INTO sauvegarde VALUES ('f', '2026-12-25T10:00:00.000Z', 1)",
        ],
        'PRAGMA user_version = $version',
      ]) {
        await ancienne.execute(ordre);
      }
      await ancienne.close();

      final t = await telephone('v');
      final famille = t.app.registre.famille;
      expect(famille.nom, 'Traoré');
      expect(famille.paliers, {'A': 7500});
      expect(famille.membres.single.numeros.single.service, 'Orange Money');
      expect(await textes(t), ['Famille créée']);
      expect(famille.rythme, 1);
      expect(famille.jourEcheance, isNull);
      // La première cotisation suivie est celle du mois de la mise à jour.
      final maintenant = DateTime.now().toUtc();
      expect(
        famille.premierMois,
        DateTime.utc(maintenant.year, maintenant.month),
      );
      expect(await t.app.sauvegarde.sauvegarder(), true);
    });
  }

  for (final version in [3, 4, 5]) {
    test('une base de la version $version garde l’argent', () async {
      final sql = await File('test/bases/v$version.sql').readAsString();
      final ancienne = await fabrique.openDatabase('${dossier.path}/v.db');
      for (final ordre in sql.split(';\n')) {
        if (ordre.trim().isNotEmpty) await ancienne.execute(ordre);
      }
      await ancienne.close();

      final t = await Telephone.ouvrir(chemin: '${dossier.path}/v.db');
      final d = t.app.registre.donnees;
      expect(d.famille.membres, hasLength(3));
      expect(d.famille.jourEcheance, 10);
      expect(d.solde(), 50000 + 5000 - 10200);
      expect(d.corrections, hasLength(1));
      expect(t.app.bilan.enRegle, 1);
      expect(d.echeances.where((e) => e.dispense == 'Études'), hasLength(1));
      final photo = d.operations.map((o) => o.photoId).nonNulls.single;
      expect(await t.stockage.lirePhoto(photo), [1, 2, 3]);
      expect(d.cagnottes, hasLength(version >= 4 ? 1 : 0));
      if (version >= 4) {
        expect(d.solde(d.cagnottes.single.id), 3000);
        expect(d.evenement('deces').nom, 'Funérailles');
      }
      expect(t.app.avis.actifs, version >= 5);
      expect(t.app.registre.verrouille, isFalse);

      // Et tout continue à s'écrire.
      final avant = await t.textes();
      await t.app.codes.definir(t.membre('Aminata Sawadogo'), '1111');
      expect((await t.textes()).skip(1), avant);
      expect(await t.app.sauvegarde.sauvegarder(), true);
    });
  }
}
