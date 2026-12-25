import 'dart:typed_data';

import 'package:cotifam/cagnottes/modeles.dart';
import 'package:cotifam/codes/empreintes.dart';
import 'package:cotifam/codes/gestion_codes.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/registre.dart';
import 'package:flutter_test/flutter_test.dart';

import 'outils.dart';

const _admin = 'Aminata Sawadogo';
const _tresorier = 'Boukary Sawadogo';
const _simple = 'Rasmata Kaboré';
final _regle = throwsA(isA<Regle>());
final _sansDroit = throwsA(
  isA<Regle>().having((r) => r.message, 'message', contains('pas le droit')),
);

void main() {
  late Telephone t;
  late String secours;
  final jour = DateTime.utc(2026, 12, 5);

  Future<void> ouvrir(String nom, String code) =>
      t.app.codes.ouvrir(t.membre(nom).id, code);

  /// Une personne par rôle, chacune avec son code.
  Future<void> preparer() async {
    await t.creer(caisse: false);
    await t.ajouter(_tresorier, tresorier: true);
    await t.ajouter(_simple, numeros: ['70000004']);
    await t.ajouter('Awa Kaboré');
    final codes = t.app.codes;
    secours = (await codes.definir(t.membre(_admin), '1111'))!;
    expect(await codes.definir(t.membre(_tresorier), '2222'), isNull);
    expect(await codes.definir(t.membre(_simple), '3333'), isNull);
  }

  setUp(() async {
    final dossier = await dossierTemporaire();
    t = await Telephone.ouvrir(chemin: '${dossier.path}/cotifam.db');
  });

  test('l’empreinte vérifie le code sans le contenir', () async {
    const e = Empreintes();
    final a = await e.creer('1234');
    expect(a, isNot(contains('1234')));
    expect(await e.creer('1234'), isNot(a), reason: 'le sel change');
    expect(await e.verifier('1234', a), isTrue);
    expect(await e.verifier('1235', a), isFalse);
  });

  test('sans code, tout reste ouvert', () async {
    await t.creer();
    expect(t.app.registre.verrouille, isFalse);
    expect(Droit.values.every(t.app.registre.peut), isTrue);
    t.app.registre.verrouiller();
    expect(t.app.registre.verrouille, isFalse);
  });

  group('droits', () {
    setUp(preparer);

    final actions = <(String, Droit), Future<void> Function()>{
      ('membre', Droit.administrer): () => t.ajouter('Issa'),
      ('rôle', Droit.administrer): () =>
          t.app.famille.enregistrerMembre(t.membre(_simple).copie(admin: true)),
      ('départ', Droit.administrer): () =>
          t.app.famille.faireQuitter(t.membre(_simple)),
      ('cotisation', Droit.administrer): () => t.app.cotisations.regler(
        paliers: const {'A': 3000},
        premierMois: DateTime.utc(2026, 12),
        rythme: 1,
        jourEcheance: null,
      ),
      ('codes', Droit.administrer): () =>
          t.app.codes.definir(t.membre('Awa Kaboré'), '9999'),
      ('retirer un code', Droit.administrer): () =>
          t.app.codes.retirer(t.membre(_simple)),
      ('code de secours', Droit.administrer): () =>
          t.app.codes.changerSecours(),
      ('solde de départ', Droit.tenirCaisse): () =>
          t.app.caisse.noterSoldeDepart(montant: 500, date: jour),
      ('paiement', Droit.tenirCaisse): () => t.app.caisse.recevoir(
        membreId: t.membre(_simple).id,
        montant: 1000,
        date: jour,
      ),
      ('dépense', Droit.tenirCaisse): () =>
          t.app.caisse.depenser(montant: 100, date: jour, motif: 'Eau'),
      ('dispense', Droit.tenirCaisse): () => t.app.cotisations.dispenser(
        t.membre(_simple),
        motif: 'Études',
        jusqua: null,
      ),
      ('fin de dispense', Droit.tenirCaisse): () =>
          t.app.cotisations.leverDispense(t.membre(_simple)),
      ('report', Droit.tenirCaisse): () =>
          t.app.cotisations.changerReport(t.membre(_simple), 500),
      ('cagnotte', Droit.tenirCaisse): () => t.app.cagnottes.enregistrer(
        titre: 'Fête',
        evenementId: 'fete',
        participation: Participation.libre,
        participants: {t.membre(_simple).id},
      ),
      ('événement', Droit.tenirCaisse): () => t.app.cagnottes
          .enregistrerEvenement(const Evenement(id: 'x', nom: 'Tabaski')),
      ('image', Droit.partager): () =>
          t.app.exterieur.partager('a.png', Uint8List(1)),
      ('message', Droit.partager): () => t.app.exterieur.partagerTexte('a'),
      ('rappel', Droit.partager): () =>
          t.app.exterieur.whatsapp('70000004', 'a'),
      ('sauvegarde', Droit.partager): () => t.app.sauvegarde.sauvegarder(),
      ('notifications', Droit.partager): () => t.app.avis.changer(actifs: true),
    };

    for (final MapEntry(key: (nom, droit), value: agir) in actions.entries) {
      test('$nom : ${droit.name}', () async {
        final permis = switch (droit) {
          Droit.administrer => [_admin],
          Droit.tenirCaisse => [_tresorier],
          Droit.partager => [_admin, _tresorier],
        };
        t.app.registre.verrouiller();
        await expectLater(agir(), _sansDroit, reason: 'verrouillé');
        const codes = {_simple: '3333', _tresorier: '2222', _admin: '1111'};
        for (final MapEntry(key: qui, value: code) in codes.entries) {
          if (permis.contains(qui)) continue;
          await ouvrir(qui, code);
          expect(t.app.registre.peut(droit), isFalse);
          await expectLater(agir(), _sansDroit, reason: qui);
        }
        for (final qui in permis) {
          await ouvrir(qui, codes[qui]!);
          expect(t.app.registre.peut(droit), isTrue);
          await agir();
        }
      });
    }

    test('clôture, correction et annulation', () async {
      await ouvrir(_tresorier, '2222');
      final c = await t.app.cagnottes.enregistrer(
        titre: 'Fête',
        evenementId: 'fete',
        participation: Participation.libre,
        participants: {t.membre(_simple).id},
      );
      final paiement = await t.app.caisse.recevoir(
        membreId: t.membre(_simple).id,
        montant: 1000,
        date: jour,
      );
      for (final (qui, code) in [(_admin, '1111'), (_simple, '3333')]) {
        await ouvrir(qui, code);
        await expectLater(t.app.cagnottes.cloturer(c), _sansDroit);
        await expectLater(t.app.caisse.annuler(paiement, 'Erreur'), _sansDroit);
        await expectLater(
          t.app.caisse.recevoir(
            membreId: t.membre(_simple).id,
            montant: 10,
            date: jour,
            remplace: paiement,
            motifCorrection: 'Erreur',
          ),
          _sansDroit,
        );
      }
      await ouvrir(_tresorier, '2222');
      await t.app.cagnottes.cloturer(c);
      await ouvrir(_admin, '1111');
      await expectLater(
        t.app.cagnottes.rouvrir(t.app.registre.donnees.cagnotte(c.id), 'Oubli'),
        _sansDroit,
      );
    });

    test('les numéros : administrateur ou trésorier', () async {
      Future<void> changer(String numero) => t.app.famille.enregistrerMembre(
        t.membre(_simple).copie(numeros: [Numero(numero)]),
      );
      await ouvrir(_tresorier, '2222');
      await changer('70000005');
      await ouvrir(_admin, '1111');
      await changer('70000006');
      await ouvrir(_simple, '3333');
      await expectLater(changer('70000007'), _sansDroit);
    });

    test('la restauration, puis le verrouillage', () async {
      await ouvrir(_tresorier, '2222');
      await t.app.sauvegarde.sauvegarder();
      final apercu = await t.app.sauvegarde.lire(t.exterieur.octets!);
      await expectLater(t.app.sauvegarde.restaurer(apercu), _sansDroit);
      await ouvrir(_simple, '3333');
      await expectLater(t.app.sauvegarde.restaurer(apercu), _sansDroit);
      await ouvrir(_admin, '1111');
      await t.app.sauvegarde.restaurer(apercu);
      expect(t.app.registre.verrouille, isTrue);
      expect((await t.app.registre.historique()).first.auteur, _admin);
      await ouvrir(_admin, '1111');
      expect(t.app.registre.verrouille, isFalse);
    });

    test('l’historique et les opérations notent la personne', () async {
      await ouvrir(_tresorier, '2222');
      final o = await t.app.caisse.recevoir(
        membreId: t.membre(_simple).id,
        montant: 1000,
        date: jour,
      );
      expect(o.auteur, _tresorier);
      expect((await t.app.registre.historique()).first.auteur, _tresorier);
      expect(await t.textes(), contains('Code créé pour $_simple'));
    });

    test('un changement de rôle vaut tout de suite', () async {
      await t.app.famille.enregistrerMembre(
        t.membre(_simple).copie(tresorier: true),
      );
      await ouvrir(_tresorier, '2222');
      expect(t.app.registre.peut(Droit.tenirCaisse), isFalse);
      await ouvrir(_simple, '3333');
      expect(t.app.registre.peut(Droit.tenirCaisse), isTrue);
    });

    test('il reste toujours un administrateur avec un code', () async {
      final admin = t.membre(_admin);
      await expectLater(t.app.codes.retirer(admin), _regle);
      await t.app.famille.enregistrerMembre(
        t.membre(_simple).copie(admin: true),
      );
      await t.app.codes.retirer(t.membre(_simple));
      await expectLater(
        t.app.famille.enregistrerMembre(admin.copie(admin: false)),
        _regle,
      );
    });

    test('un départ retire le code, même pour qui a créé la famille', () async {
      await t.app.famille.faireQuitter(t.membre(_simple));
      expect(t.app.codes.personnes.map((m) => m.nom), [_admin, _tresorier]);
      await t.app.famille.enregistrerMembre(
        t.membre(_tresorier).copie(admin: true),
      );
      await ouvrir(_tresorier, '2222');
      await t.app.famille.faireQuitter(t.membre(_admin));
      expect(t.app.registre.famille.moi, t.membre(_tresorier).id);
      expect(t.app.codes.personnes.single.nom, _tresorier);
      await expectLater(
        t.app.famille.faireQuitter(t.membre(_tresorier)),
        _regle,
      );
    });

    test('retirer le dernier code rouvre tout', () async {
      await t.app.codes.retirer(t.membre(_tresorier));
      await t.app.codes.retirer(t.membre(_simple));
      await t.app.codes.retirer(t.membre(_admin));
      expect(t.app.registre.verrouille, isFalse);
      expect(Droit.values.every(t.app.registre.peut), isTrue);
      expect(t.app.registre.donnees.reglages, isEmpty);
    });
  });

  test('le premier code est celui d’un administrateur', () async {
    await t.creer();
    await t.ajouter(_simple);
    await expectLater(t.app.codes.definir(t.membre(_simple), '3333'), _regle);
    for (final mauvais in ['123', '123456789', '12a4', '']) {
      await expectLater(t.app.codes.definir(t.membre(_admin), mauvais), _regle);
    }
    await t.app.codes.definir(t.membre(_admin), '1111');
    expect(t.app.registre.verrouille, isFalse);
  });

  test('changer son propre code demande l’ancien', () async {
    await preparer();
    await ouvrir(_simple, '3333');
    final moi = t.membre(_simple);
    await expectLater(t.app.codes.definir(moi, '4444'), _regle);
    await expectLater(t.app.codes.definir(moi, '4444', ancien: '0000'), _regle);
    await t.app.codes.definir(moi, '4444', ancien: '3333');
    await expectLater(ouvrir(_simple, '3333'), _regle);
    await ouvrir(_simple, '4444');
    // Verrouillé, personne ne change rien, même avec le bon code.
    t.app.registre.verrouiller();
    await expectLater(
      t.app.codes.definir(t.membre(_admin), '5555', ancien: '1111'),
      _sansDroit,
    );
  });

  test('l’attente grandit, et reste après un redémarrage', () async {
    final dossier = await dossierTemporaire();
    final chemin = '${dossier.path}/codes.db';
    t = await Telephone.ouvrir(chemin: chemin);
    await preparer();
    for (var i = 1; i < GestionCodes.essaisLibres; i++) {
      await expectLater(ouvrir(_admin, '0000'), _regle);
    }
    await expectLater(
      ouvrir(_admin, '0000'),
      throwsA(
        isA<Regle>().having((r) => r.message, 'message', contains('30 s')),
      ),
    );
    await t.stockage.fermer();
    t = await Telephone.ouvrir(chemin: chemin);
    expect(t.app.registre.verrouille, isTrue);
    await expectLater(ouvrir(_admin, '1111'), _regle, reason: 'trop tôt');
    await ouvrir(_tresorier, '2222');
    t.maintenant = t.maintenant.add(const Duration(seconds: 31));
    await expectLater(ouvrir(_admin, '0000'), _regle);
    t.maintenant = t.maintenant.add(const Duration(seconds: 31));
    await expectLater(ouvrir(_admin, '1111'), _regle, reason: 'une minute');
    t.maintenant = t.maintenant.add(const Duration(seconds: 31));
    await ouvrir(_admin, '1111');
    expect(t.app.registre.donnees.utilisateurs[t.membre(_admin).id]!.essais, 0);
    expect(GestionCodes.attenteApres(6), const Duration(minutes: 1));
    expect(GestionCodes.attenteApres(100), const Duration(hours: 1));
  });

  test('le code de secours sert une fois, à un administrateur', () async {
    await preparer();
    t.app.registre.verrouiller();
    Future<void> depanner(String nom, String avec) =>
        t.app.depanner(membreId: t.membre(nom).id, secours: avec, code: '7777');
    await expectLater(depanner(_admin, 'ABCDEFGHJKMN'), _regle);
    await expectLater(depanner(_tresorier, secours), _regle);
    expect(t.app.registre.verrouille, isTrue);
    await depanner(_admin, GestionCodes.afficherSecours(secours).toLowerCase());
    expect(t.app.registre.acteur.nom, _admin);
    expect(t.app.registre.verrouille, isFalse);
    expect(t.app.secoursAMontrer.value, isNot(secours));
    await expectLater(depanner(_admin, secours), _regle);
    await ouvrir(_admin, '7777');
  });
}
