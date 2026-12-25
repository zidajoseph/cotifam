import 'package:cotifam/cagnottes/modeles.dart';
import 'package:cotifam/caisse/modeles.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/registre.dart';
import 'package:flutter_test/flutter_test.dart';

import 'outils.dart';

final _regle = throwsA(isA<Regle>());

void main() {
  late String chemin;
  late Telephone t;
  final jour = DateTime.utc(2026, 12, 5);

  setUp(() async {
    chemin = '${(await dossierTemporaire()).path}/c.db';
    t = await Telephone.ouvrir(chemin: chemin);
    await t.creer();
    await t.ajouter('Boukary');
    await t.ajouter('Rasmata', palier: 'B');
    await t.app.caisse.noterSoldeDepart(montant: 100000, date: jour);
  });

  Set<String> tous() => {for (final m in t.app.registre.famille.actifs) m.id};

  Future<Cagnotte> creer({
    Participation participation = Participation.libre,
    Map<String, int> montants = const {},
    Cagnotte? ancienne,
    Set<String>? participants,
    int? objectif,
  }) => t.app.cagnottes.enregistrer(
    ancienne: ancienne,
    titre: 'Mariage d’Issa',
    evenementId: 'mariage',
    personne: 'Issa',
    objectif: objectif,
    participation: participation,
    montants: montants,
    participants: participants ?? tous(),
  );

  Future<Operation> donner(
    Cagnotte c,
    int montant, {
    String? nom,
    String? tiers,
    String? numero,
  }) => t.app.caisse.recevoir(
    membreId: nom == null ? null : t.membre(nom).id,
    tiers: tiers,
    cagnotteId: c.id,
    montant: montant,
    date: jour,
    numero: numero,
  );

  Soldes etat(Cagnotte c) => (
    caisse: t.app.registre.donnees.solde(),
    cagnotte: t.app.registre.donnees.solde(c.id),
  );

  test('une cagnotte se compte à part, même après un redémarrage', () async {
    final c = await creer(
      participation: Participation.paliers,
      montants: {'A': 6000, 'B': 3000, 'C': 1000},
      objectif: 50000,
    );
    await donner(c, 6000, nom: 'Boukary');
    await donner(c, 1000, nom: 'Rasmata');
    await donner(c, 5000, tiers: 'Tante Awa');
    await t.app.caisse.depenser(
      montant: 4000,
      frais: 100,
      date: jour,
      motif: 'Tissus',
      cagnotteId: c.id,
    );
    await t.stockage.fermer();
    t = await Telephone.ouvrir(chemin: chemin);

    final lue = t.app.registre.donnees.cagnottes.single;
    expect(lue.montants, {'A': 6000, 'B': 3000, 'C': 1000});
    final bilan = t.app.cagnottes.bilan(lue);
    expect(bilan.recu, 12000);
    expect(bilan.depense, 4100);
    expect(bilan.solde, 7900);
    expect(bilan.cible, 50000);
    expect(bilan.donateurs, 3);
    expect(bilan.aRelancer.map((p) => (p.membre.nom, p.reste)), [
      ('Aminata Sawadogo', 6000),
      ('Rasmata', 2000),
    ]);
    expect(etat(lue), (caisse: 100000, cagnotte: 7900));
    // Une participation ne paie pas la cotisation.
    final compte = t.app.registre.donnees.compte(t.membre('Boukary'), jour);
    expect(compte.reste, 10000);
    expect(t.app.bilan.depense, 0);
  });

  test('clore en remettant le reste, puis rouvrir', () async {
    var c = await creer();
    await donner(c, 20000, nom: 'Boukary', numero: '76000001');
    await donner(c, 5000, nom: 'Rasmata');
    // Payé en espèces au-delà de ce que la cagnotte a en espèces.
    await t.app.caisse.depenser(
      montant: 7000,
      date: jour,
      motif: 'Repas',
      cagnotteId: c.id,
    );
    final avant = {...t.app.registre.donnees.poches};
    await t.app.cagnottes.cloturer(c, beneficiaire: 'Issa');

    c = t.app.registre.donnees.cagnotte(c.id);
    expect(c.ouverte, isFalse);
    expect(etat(c), (caisse: 100000, cagnotte: 0));
    expect(
      t.app.registre.donnees.pochesDe(c.id).values,
      everyElement(0),
      reason: 'rien ne traîne sur un numéro',
    );
    final d = t.app.registre.donnees;
    expect(
      d.poches.values.fold(0, (a, b) => a + b),
      avant.values.fold(0, (a, b) => a + b) - 18000,
    );
    expect(t.app.cagnottes.bilan(c).remis, 18000);
    expect(
      simple((await t.textes()).first),
      'Cagnotte « Mariage d’Issa » close. Reste de 18 000 F remis à Issa',
    );

    // Close, elle n'accepte plus rien.
    final o = d.actives.firstWhere((o) => o.cagnotteId == c.id);
    await expectLater(donner(c, 1000, nom: 'Boukary'), _regle);
    await expectLater(t.app.caisse.annuler(o, 'Essai'), _regle);
    await expectLater(creer(ancienne: c), _regle);
    await expectLater(t.app.cagnottes.cloturer(c), _regle);

    await expectLater(t.app.cagnottes.rouvrir(c, ''), _regle);
    await t.app.cagnottes.rouvrir(c, 'Un don de plus');
    c = t.app.registre.donnees.cagnotte(c.id);
    expect(etat(c), (caisse: 100000, cagnotte: 18000));
    expect(t.app.registre.donnees.poches, avant);
    await donner(c, 1000, nom: 'Boukary');
    expect(etat(c).cagnotte, 19000);
  });

  test('clore en versant le reste dans la caisse', () async {
    var c = await creer();
    await donner(c, 8000, nom: 'Boukary', numero: '76000001');
    await t.app.cagnottes.cloturer(c);
    c = t.app.registre.donnees.cagnotte(c.id);
    expect(etat(c), (caisse: 108000, cagnotte: 0));
    expect(t.app.cagnottes.bilan(c).verse, 8000);
    // L'argent n'a pas bougé de téléphone.
    expect(t.app.registre.donnees.poches, {null: 100000, '76000001': 8000});
    final compte = t.app.registre.donnees.compte(t.membre('Boukary'), jour);
    expect(compte.reste, 10000, reason: 'ce n’est pas une cotisation');

    // Seule la réouverture défait une clôture, des deux côtés à la fois.
    final verse = t.app.registre.donnees.actives.firstWhere(
      (o) => o.type == TypeOperation.transfert && o.cagnotteId == null,
    );
    await expectLater(t.app.caisse.annuler(verse, 'Essai'), _regle);
  });

  test('un manque est couvert par la caisse commune', () async {
    var c = await creer();
    await donner(c, 2000, nom: 'Boukary');
    await t.app.caisse.depenser(
      montant: 5000,
      date: jour,
      motif: 'Repas',
      cagnotteId: c.id,
    );
    await t.app.cagnottes.cloturer(c, beneficiaire: 'Issa');
    c = t.app.registre.donnees.cagnotte(c.id);
    expect(etat(c), (caisse: 97000, cagnotte: 0));
    expect(t.app.cagnottes.bilan(c).remis, 0);
    expect(t.app.cagnottes.bilan(c).verse, -3000);
  });

  test('changer de palier ne change pas ce qui a été demandé', () async {
    const montants = {'A': 6000, 'B': 3000, 'C': 1000};
    var c = await creer(
      participation: Participation.paliers,
      montants: montants,
    );
    final id = t.membre('Boukary').id;
    await t.app.famille.enregistrerMembre(
      t.membre('Boukary').copie(palier: 'C'),
    );
    final issa = await t.ajouter('Issa', palier: 'C');
    c = await creer(
      ancienne: c,
      participation: Participation.paliers,
      montants: montants,
    );
    expect(c.participants[id], 6000);
    expect(c.participants[issa.id], 1000);
    c = await creer(
      ancienne: c,
      participation: Participation.fixe,
      montants: {'A': 2000},
      participants: tous()..remove(issa.id),
    );
    expect(c.participants.values, everyElement(2000));
    final textes = (await t.textes()).take(2).map(simple);
    expect(textes, [
      'Cagnotte « Mariage d’Issa », participants retirés : Issa',
      'Cagnotte « Mariage d’Issa », 2 000 F par personne',
    ]);
  });

  test('un paiement peut changer de destination', () async {
    final c = await creer();
    final o = await t.app.caisse.recevoir(
      membreId: t.membre('Boukary').id,
      montant: 5000,
      date: jour,
    );
    await t.app.caisse.recevoir(
      membreId: t.membre('Boukary').id,
      cagnotteId: c.id,
      montant: 5000,
      date: jour,
      remplace: o,
      motifCorrection: 'C’était pour le mariage',
    );
    expect(etat(c), (caisse: 100000, cagnotte: 5000));
  });

  test('les saisies impossibles sont refusées', () async {
    await expectLater(creer(participants: {}), _regle);
    final c = await creer();
    await expectLater(donner(c, 1000), _regle);
    await expectLater(donner(c, 1000, tiers: ' '), _regle);
    await expectLater(
      t.app.caisse.recevoir(tiers: 'Awa', montant: 1000, date: jour),
      _regle,
    );
  });

  test('la famille complète la liste des événements', () async {
    final g = t.app.cagnottes;
    await g.enregistrerEvenement(
      Evenement(id: nouvelId(), nom: ' Fête  des mères '),
    );
    await g.enregistrerEvenement(
      const Evenement(id: 'dot', nom: 'Dot', masque: true),
    );
    await g.enregistrerEvenement(
      const Evenement(id: 'deces', nom: 'Funérailles'),
    );
    await expectLater(
      g.enregistrerEvenement(Evenement(id: nouvelId(), nom: 'MARIAGE')),
      _regle,
    );
    await t.stockage.fermer();
    t = await Telephone.ouvrir(chemin: chemin);
    final d = t.app.registre.donnees;
    expect(d.evenements, hasLength(11));
    expect(d.evenements.last.nom, 'Fête des mères');
    expect(d.evenement('dot').masque, isTrue);
    expect(d.evenement('deces').nom, 'Funérailles');
    expect((await t.textes()).take(3), [
      'Événement Décès renommé Funérailles',
      'Événement masqué : Dot',
      'Événement ajouté : Fête des mères',
    ]);
  });
}

typedef Soldes = ({int caisse, int cagnotte});
