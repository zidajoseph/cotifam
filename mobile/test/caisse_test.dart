import 'dart:typed_data';

import 'package:cotifam/caisse/gestion_caisse.dart';
import 'package:cotifam/caisse/modeles.dart';
import 'package:cotifam/cotisations/calculs.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/registre.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'grande_famille.dart';
import 'outils.dart';

final _regle = throwsA(isA<Regle>());
DateTime _jour(int a, int m, int j) => DateTime.utc(a, m, j);

void main() {
  late Telephone t;
  GestionCaisse caisse() => t.app.caisse;
  Compte compte(String nom) =>
      t.app.registre.donnees.compte(t.membre(nom), t.app.registre.aujourdhui);
  Future<Operation> payer(String nom, int montant, {String? reference}) =>
      caisse().recevoir(
        membreId: t.membre(nom).id,
        montant: montant,
        date: t.app.registre.aujourdhui,
        reference: reference,
      );

  setUp(() async => t = await Telephone.ouvrir());

  group('calendrier', () {
    test('la limite tombe au jour choisi du dernier mois', () {
      expect(limiteDe(_jour(2027, 2, 1), 1, null), _jour(2027, 2, 28));
      expect(limiteDe(_jour(2026, 12, 1), 3, null), _jour(2027, 2, 28));
      expect(limiteDe(_jour(2026, 12, 1), 3, 5), _jour(2027, 2, 5));
      expect(limiteDe(_jour(2027, 1, 1), 12, null), _jour(2027, 12, 31));
    });

    test('les périodes ont un nom lisible', () {
      Periode p(int a, int m, int mois) =>
          Periode(debut: _jour(a, m, 1), mois: mois, limite: _jour(a, m, 1));
      expect(p(2026, 12, 1).nom, 'décembre 2026');
      expect(p(2027, 1, 3).nom, 'janvier à mars 2027');
      expect(p(2026, 12, 3).nom, 'décembre 2026 à février 2027');
      expect(p(2027, 1, 12).nom, 'année 2027');
      expect(p(2027, 4, 1).nomApresDe, 'd’avril 2027');
      expect(p(2027, 1, 12).nomApresDe, 'de l’année 2027');
    });

    test('rouvrir après plusieurs mois crée toutes les périodes', () async {
      await t.creer();
      expect(t.app.registre.donnees.periodes, hasLength(1));
      await t.allerAu(2027, 3, 1);
      expect(t.app.registre.donnees.periodes.map((p) => p.nom), [
        'décembre 2026',
        'janvier 2027',
        'février 2027',
        'mars 2027',
      ]);
      await t.app.ouvrir();
      expect(t.app.registre.donnees.echeances, hasLength(4));
    });
  });

  test(
    'six mois d’une famille : avance, retard, dispense, correction',
    () async {
      await t.creer(jourEcheance: 10);
      await t.ajouter('Boukary');
      await t.ajouter('Rasmata', palier: 'B');
      await t.ajouter('Karim', palier: 'C');
      await caisse().noterSoldeDepart(montant: 50000, date: _jour(2026, 12, 1));

      // Décembre : avance de Boukary, paiement partiel de Rasmata.
      await payer('Boukary', 35000);
      await payer('Rasmata', 3000);
      await t.app.cotisations.dispenser(
        t.membre('Karim'),
        motif: 'Études',
        jusqua: _jour(2027, 3, 1),
      );
      expect(compte('Boukary').etat, Etat.enAvance);
      expect(compte('Boukary').avance, 25000);
      expect(compte('Rasmata').etat, Etat.partiel);
      expect(compte('Karim').etat, Etat.dispense);
      expect(compte('Aminata Sawadogo').etat, Etat.aPayer);

      // Le 10 on peut encore payer, le 11 on est en retard.
      await t.allerAu(2026, 12, 10);
      expect(compte('Rasmata').etat, Etat.partiel);
      await t.allerAu(2026, 12, 11);
      expect(compte('Rasmata').etat, Etat.enRetard);
      expect(compte('Rasmata').retard, 2000);

      // Mai, sixième mois. Karim doit payer depuis mars.
      await t.allerAu(2027, 5, 5);
      expect(compte('Boukary').lignes.map((l) => l.paye), [
        10000, 10000, 10000, 5000, 0, 0, //
      ]);
      expect(compte('Boukary').retard, 15000);
      expect(compte('Boukary').reste, 25000);
      expect(compte('Karim').lignes.map((l) => l.du), [
        0,
        0,
        0,
        2000,
        2000,
        2000,
      ]);
      expect(compte('Karim').retard, 4000);

      // Une erreur de saisie se corrige, l'ancienne ligne reste visible.
      final faux = await payer('Rasmata', 72000);
      expect(compte('Rasmata').etat, Etat.enAvance);
      final juste = await caisse().recevoir(
        membreId: t.membre('Rasmata').id,
        montant: 27000,
        date: _jour(2027, 5, 5),
        remplace: faux,
        motifCorrection: 'Chiffres inversés',
      );
      expect(compte('Rasmata').etat, Etat.aJour);
      final d = t.app.registre.donnees;
      expect(d.operations, hasLength(5));
      expect(d.corrections[faux.id]!.remplaceePar, juste.id);
      expect(d.solde(), 50000 + 35000 + 3000 + 27000);
      expect(
        simple((await t.textes()).first),
        'Corrigé : Cotisation, Rasmata, 72 000 F, Espèces devient Cotisation, '
        'Rasmata, 27 000 F, Espèces. Motif : Chiffres inversés',
      );
    },
  );

  test('retard et avance d’avant Cotifam', () async {
    await t.creer();
    await t.ajouter('Issa');
    await t.ajouter('Salif');
    await t.app.cotisations.changerReport(t.membre('Issa'), -4000);
    await t.app.cotisations.changerReport(t.membre('Salif'), 15000);
    expect(compte('Issa').etat, Etat.enRetard);
    expect(compte('Issa').retard, 4000);
    expect(compte('Salif').avance, 5000);
    await payer('Issa', 5000);
    expect(compte('Issa').etat, Etat.partiel);
    expect(t.app.registre.donnees.solde(), 5000);
  });

  group('réglages', () {
    Future<void> regler(
      Map<String, int> paliers, {
      int rythme = 1,
      int? jour,
      DateTime? premierMois,
      bool desMaintenant = false,
    }) => t.app.cotisations.regler(
      paliers: paliers,
      premierMois: premierMois ?? t.app.registre.famille.premierMois,
      rythme: rythme,
      jourEcheance: jour,
      desMaintenant: desMaintenant,
    );

    test('avant tout paiement, le changement refait les périodes', () async {
      await t.creer();
      await t.ajouter('Issa');
      await regler({'A': 7000}, rythme: 3, premierMois: _jour(2026, 7, 1));
      final d = t.app.registre.donnees;
      expect(d.periodes.map((p) => p.nom), [
        'juillet à septembre 2026',
        'octobre à décembre 2026',
      ]);
      expect(compte('Issa').lignes.map((l) => l.du), [7000, 7000]);
    });

    test('ensuite, il attend la prochaine période', () async {
      await t.creer(paliers: {'A': 5000});
      await payer('Aminata Sawadogo', 5000);
      await regler({'A': 9000}, rythme: 3, jour: 5);
      expect(compte('Aminata Sawadogo').etat, Etat.aJour);
      expect(
        (await t.textes()).first,
        'Changement appliqué à partir de janvier à mars 2027',
      );
      await t.allerAu(2027, 1, 2);
      final d = t.app.registre.donnees;
      expect(d.periodes.last.nom, 'janvier à mars 2027');
      expect(d.periodes.last.limite, _jour(2027, 3, 5));
      expect(compte('Aminata Sawadogo').reste, 9000);
    });

    test('ou s’applique dès maintenant, sur demande', () async {
      await t.creer(paliers: {'A': 5000});
      await payer('Aminata Sawadogo', 5000);
      await regler({'A': 6000}, desMaintenant: true);
      expect(compte('Aminata Sawadogo').reste, 1000);
    });

    test('un nouveau membre cotise depuis la période choisie', () async {
      await t.creer();
      await t.allerAu(2027, 2, 3);
      await t.ajouter('Issa', cotiseDepuis: _jour(2027, 2, 1));
      await t.ajouter('Awa', cotiseDepuis: _jour(2027, 3, 1));
      await t.ajouter('Salif');
      expect(compte('Issa').lignes, hasLength(1));
      expect(compte('Awa').lignes, isEmpty);
      expect(compte('Awa').etat, Etat.aJour);
      expect(compte('Salif').lignes, hasLength(3));
    });

    test('un membre parti ne doit plus rien de nouveau', () async {
      await t.creer();
      await t.ajouter('Issa');
      await t.app.famille.faireQuitter(t.membre('Issa'));
      await t.allerAu(2027, 2, 3);
      expect(compte('Issa').lignes, hasLength(1));
    });
  });

  group('opérations', () {
    test('une référence déjà enregistrée est refusée', () async {
      await t.creer();
      final o = await payer('Aminata Sawadogo', 1000, reference: 'ab-123456');
      await expectLater(
        payer('Aminata Sawadogo', 1000, reference: ' AB-123456 '),
        _regle,
      );
      await caisse().annuler(o, 'Doublon');
      await payer('Aminata Sawadogo', 1000, reference: 'AB-123456');
      expect(t.app.registre.donnees.solde(), 1000);
    });

    test('corriger garde la référence, même si la base a été relue', () async {
      await t.creer();
      final o = await payer('Aminata Sawadogo', 5000, reference: 'REF123');
      // Se verrouiller puis revenir relit les données.
      await t.app.registre.charger();
      await caisse().recevoir(
        membreId: o.membreId,
        montant: 6000,
        date: o.date,
        reference: o.reference,
        remplace: o,
        motifCorrection: 'erreur de frappe',
      );
      expect(t.app.registre.donnees.solde(), 6000);
    });

    test('dépense avec frais et photo, puis correction du tout', () async {
      await t.creer();
      await payer('Aminata Sawadogo', 40000);
      final photo = Uint8List.fromList(List.generate(1200000, (i) => i % 251));
      final o = await caisse().depenser(
        montant: 15000,
        frais: 200,
        date: _jour(2026, 12, 4),
        motif: 'Chaises',
        beneficiaire: 'Location Wend',
        photo: photo,
      );
      expect(t.app.registre.donnees.solde(), 24800);
      expect(await t.stockage.lirePhoto(o.photoId!), photo);
      expect(await t.stockage.lirePhoto('inconnue'), isNull);

      await caisse().depenser(
        montant: 12000,
        date: _jour(2026, 12, 4),
        motif: 'Chaises',
        photoId: o.photoId,
        remplace: o,
        motifCorrection: 'Remise obtenue',
      );
      final d = t.app.registre.donnees;
      expect(d.solde(), 28000);
      expect(d.corrections, hasLength(2));
      expect(d.actives.last.photoId, o.photoId);
    });

    test('un retrait déplace l’argent, seuls les frais sortent', () async {
      await t.creer();
      await caisse().noterSoldeDepart(
        montant: 30000,
        date: _jour(2026, 12, 1),
        numero: '76000001',
      );
      final o = await caisse().deplacer(
        montant: 20000,
        frais: 300,
        date: _jour(2026, 12, 2),
        de: '76000001',
        vers: null,
      );
      var d = t.app.registre.donnees;
      expect(d.poches, {'76000001': 9700, null: 20000});
      expect(d.solde(), 29700);
      expect(caisse().poches, [null, '76000001']);
      await caisse().annuler(o, 'Pas fait');
      d = t.app.registre.donnees;
      expect(d.poches, {'76000001': 30000});
    });

    test('les saisies impossibles sont refusées', () async {
      await t.creer();
      final avant = await t.textes();
      await expectLater(payer('Aminata Sawadogo', 0), _regle);
      await expectLater(
        caisse().recevoir(
          membreId: t.membre('Aminata Sawadogo').id,
          montant: 1000,
          date: _jour(2026, 12, 6),
        ),
        _regle,
      );
      await expectLater(
        caisse().deplacer(
          montant: 1,
          date: _jour(2026, 12, 1),
          de: null,
          vers: null,
        ),
        _regle,
      );
      expect(await t.textes(), avant);
      final o = await payer('Aminata Sawadogo', 1000);
      await expectLater(caisse().annuler(o, ' '), _regle);
      await caisse().annuler(o, 'Erreur');
      await expectLater(caisse().annuler(o, 'Erreur'), _regle);
    });

    test('retenir le numéro lu dans un SMS', () async {
      await t.creer();
      await caisse().recevoir(
        membreId: t.membre('Aminata Sawadogo').id,
        montant: 1000,
        date: _jour(2026, 12, 1),
        retenirNumero: '70000009',
      );
      expect(t.membre('Aminata Sawadogo').numeros.single.valeur, '70000009');
    });

    test('la base refuse de modifier l’argent enregistré', () async {
      final dossier = await dossierTemporaire();
      final chemin = '${dossier.path}/c.db';
      final u = await Telephone.ouvrir(chemin: chemin);
      await u.creer();
      final o = await u.app.caisse.noterSoldeDepart(
        montant: 1000,
        date: _jour(2026, 12, 1),
      );
      await u.app.caisse.annuler(o, 'Essai');
      final base = await databaseFactoryFfiNoIsolate.openDatabase(
        chemin,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      for (final table in ['operation', 'correction', 'historique']) {
        await expectLater(base.delete(table), throwsException);
      }
      await expectLater(
        base.update('operation', {'montant': 5}),
        throwsException,
      );
      await base.close();
    });
  });

  test('un téléphone plein ouvre quand même les données', () async {
    final dossier = await dossierTemporaire();
    final plein = await Telephone.ouvrir(chemin: '${dossier.path}/p.db');
    await plein.creer();
    await plein.casserLaBase('periode');
    await plein.allerAu(2027, 1, 5);
    expect(plein.app.registre.famille.nom, 'Sawadogo');
    expect(plein.app.registre.donnees.periodes, hasLength(1));
  });

  test('60 membres pendant 5 ans : les comptes restent justes', () async {
    await remplirGrandeFamille(t.app);
    await t.app.ouvrir();
    final d = t.app.registre.donnees;
    final bilan = t.app.bilan;
    expect(d.periodes, hasLength(60));
    expect(d.echeances, hasLength(3600));
    expect(bilan.enRegle, 59);
    expect(bilan.comptes.values.last.reste, 300000);
    expect(d.solde(), 59 * 60 * 5000 - 60 * 100000);
    expect(d.cagnottes.map((c) => d.solde(c.id)), everyElement(80000));
    await payer('Prénom59 Nom-de-famille', 300000);
    expect(t.app.bilan.enRegle, 60);
  });

  test('les montants négatifs gardent leur signe', () {
    expect(simple(afficherMontant(-125000)), '-125 000 F');
  });
}
