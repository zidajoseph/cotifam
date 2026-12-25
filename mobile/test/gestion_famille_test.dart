import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/registre.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'outils.dart';

/// Ces tests utilisent une vraie base SQLite, dans un dossier temporaire.
void main() {
  late String chemin;
  late Telephone t;

  setUp(() async {
    chemin = '${(await dossierTemporaire()).path}/cotifam.db';
    t = await Telephone.ouvrir(chemin: chemin);
  });

  Future<void> redemarrer() async {
    await t.stockage.fermer();
    t = await Telephone.ouvrir(chemin: chemin);
  }

  Membre membre(String nom) => t.membre(nom);
  Future<List<String>> textes() => t.textes();
  Future<void> regler(Map<String, int> paliers) => t.app.cotisations.regler(
    paliers: paliers,
    premierMois: t.app.registre.famille.premierMois,
    rythme: 1,
    jourEcheance: null,
  );

  Future<void> creer() => t.app.famille.creer(
    nom: ' Sawadogo ',
    monNom: 'Aminata  Sawadogo',
    jeGardeLaCaisse: true,
    paliers: {'A': 10000, 'B': 5000, 'C': 2000},
  );

  test('la famille est retrouvée après un redémarrage', () async {
    expect(t.app.registre.donneesOuNul, isNull);
    await creer();
    await t.app.famille.enregistrerMembre(
      Membre(
        id: nouvelId(),
        nom: 'Boukary',
        palier: 'B',
        numeros: const [Numero('70000004'), Numero('65000004')],
      ),
    );
    await redemarrer();

    final famille = t.app.registre.famille;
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
    await t.app.famille.enregistrerMembre(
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
    await t.app.famille.enregistrerMembre(
      moi.copie(numeros: const [Numero('76000001', service: 'Orange Money')]),
    );
    await t.app.famille.enregistrerMembre(moi.copie(numeros: const []));

    expect((await textes()).take(2), [
      'Numéro de dépôt retiré : Orange Money 76\u00a000\u00a000\u00a001',
      'Numéro de dépôt ajouté : Orange Money 76\u00a000\u00a000\u00a001',
    ]);
  });

  test('un membre parti disparaît de la liste mais reste en base', () async {
    await creer();
    await t.app.famille.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Salif', palier: 'C'),
    );
    await t.app.famille.faireQuitter(membre('Salif'));
    await redemarrer();

    expect(t.app.registre.famille.actifs.map((m) => m.nom), [
      'Aminata Sawadogo',
    ]);
    expect(membre('Salif').actif, isFalse);
    expect((await textes()).first, 'Salif quitte la famille');
  });

  test('les règles de la famille sont respectées', () async {
    await creer();
    final moi = membre('Aminata Sawadogo');
    await t.app.famille.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Issa', palier: 'A', tresorier: true),
    );
    final avant = await textes();

    final regle = throwsA(isA<Regle>());
    await expectLater(
      t.app.famille.enregistrerMembre(moi.copie(admin: false)),
      regle,
    );
    await expectLater(
      t.app.famille.enregistrerMembre(moi.copie(nom: ' ')),
      regle,
    );
    await expectLater(t.app.famille.faireQuitter(membre('Issa')), regle);
    await expectLater(t.app.famille.faireQuitter(moi), regle);
    await expectLater(creer(), regle);
    expect(await textes(), avant);
  });

  test('un enregistrement sans changement n’ajoute rien', () async {
    await creer();
    final avant = await textes();
    await t.app.famille.enregistrerMembre(membre('Aminata Sawadogo'));
    expect(await textes(), avant);
  });

  test('changer un palier est noté dans l’historique', () async {
    await creer();
    await regler({'A': 15000, 'B': 5000, 'C': 2000});
    await redemarrer();

    expect(t.app.registre.famille.paliers['A'], 15000);
    expect(
      (await textes()).first,
      'Palier A : 10\u00a0000\u00a0F devient 15\u00a0000\u00a0F',
    );
  });

  test('passer d’un montant unique aux paliers, et revenir', () async {
    await t.app.famille.creer(
      nom: 'Kaboré',
      monNom: 'Rasmata',
      jeGardeLaCaisse: false,
      paliers: {'A': 5000},
    );
    expect(t.app.registre.famille.parPaliers, isFalse);
    expect((await textes())[1], 'Cotisation : 5\u00a0000\u00a0F pour tous');

    await regler({'A': 5000, 'B': 3000, 'C': 1000});
    await t.app.famille.enregistrerMembre(
      Membre(id: nouvelId(), nom: 'Issa', palier: 'C'),
    );
    await redemarrer();
    expect(t.app.registre.famille.parPaliers, isTrue);
    expect(membre('Rasmata').palier, 'A');
    expect((await textes()).first, 'Issa rejoint la famille, palier C');

    await regler({'A': 4000});
    await redemarrer();
    expect(t.app.registre.famille.paliers, {'A': 4000});
    expect(membre('Issa').palier, 'A');
    await regler({'A': 6000});
    expect(
      (await textes()).first,
      'Cotisation : 4\u00a0000\u00a0F devient 6\u00a0000\u00a0F',
    );
  });

  test('la base refuse de modifier ou d’effacer l’historique', () async {
    await creer();
    await t.stockage.fermer();
    final base = await databaseFactoryFfiNoIsolate.openDatabase(chemin);
    await expectLater(base.delete('historique'), throwsException);
    await expectLater(
      base.update('historique', {'texte': 'autre'}),
      throwsException,
    );
    await base.close();
    t = await Telephone.ouvrir(chemin: chemin);
    expect(await textes(), hasLength(4));
  });
}
