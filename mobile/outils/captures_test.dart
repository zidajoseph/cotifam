// Captures de la fiche Google Play, avec une famille inventée.
// Voir outils/images.py pour les commandes.
import 'dart:io';

import 'package:cotifam/cagnottes/modeles.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/outils.dart';
import '../test/outils_ecran.dart';

Future<void> _polices() async {
  final dossier =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  Future<ByteData> lire(String nom) async =>
      ByteData.sublistView(await File('$dossier/$nom').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final graisse in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(lire('Roboto-$graisse.ttf'));
  }
  await roboto.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(lire('MaterialIcons-Regular.otf'))).load();
}

/// Les numéros commencent par 10, une série peu susceptible d'être à quelqu'un :
/// ces images sont publiques.
Future<void> _famille(Telephone t) async {
  await t.creer(jourEcheance: 10);
  for (final (nom, palier, numero) in [
    ('Boukary Sawadogo', 'A', '10000002'),
    ('Rasmata Kaboré', 'B', '10000004'),
    ('Issa Sawadogo', 'C', '10000005'),
    ('Mariam Ouédraogo', 'B', '10000006'),
    ('Salif Sawadogo', 'A', '10000007'),
    ('Awa Kaboré', 'C', '10000008'),
  ]) {
    await t.ajouter(nom, palier: palier, numeros: [numero]);
  }
  await t.app.famille.enregistrerMembre(
    t
        .membre('Aminata Sawadogo')
        .copie(
          numeros: const [
            Numero('10000001', service: 'Orange Money'),
            Numero('10000009', service: 'Moov Money'),
          ],
        ),
  );
  final jour = DateTime.utc(2026, 12, 3);
  final caisse = t.app.caisse;
  await caisse.noterSoldeDepart(
    montant: 85000,
    date: DateTime.utc(2026, 12),
    numero: '10000001',
  );
  for (final (nom, montant, numero) in [
    ('Aminata Sawadogo', 10000, '10000001'),
    ('Boukary Sawadogo', 10000, '10000001'),
    ('Mariam Ouédraogo', 5000, '10000009'),
    ('Awa Kaboré', 2000, null),
  ]) {
    await caisse.recevoir(
      membreId: t.membre(nom).id,
      montant: montant,
      date: jour,
      numero: numero,
    );
  }
  await caisse.depenser(
    montant: 15000,
    motif: 'Médicaments de grand-mère',
    date: DateTime.utc(2026, 12, 4),
    numero: '10000001',
  );
  final c = await t.app.cagnottes.enregistrer(
    titre: 'Mariage d’Issa',
    evenementId: 'mariage',
    membreId: t.membre('Issa Sawadogo').id,
    objectif: 60000,
    limite: DateTime.utc(2027, 1, 15),
    participation: Participation.paliers,
    montants: {'A': 10000, 'B': 5000, 'C': 2000},
    participants: {
      for (final m in t.app.registre.famille.membres)
        if (m.prenom != 'Issa') m.id,
    },
  );
  for (final (nom, montant) in [
    ('Aminata Sawadogo', 10000),
    ('Salif Sawadogo', 10000),
    ('Rasmata Kaboré', 2000),
  ]) {
    await caisse.recevoir(
      cagnotteId: c.id,
      membreId: t.membre(nom).id,
      montant: montant,
      date: jour,
      numero: '10000001',
    );
  }
  await caisse.recevoir(
    cagnotteId: c.id,
    tiers: 'Tante Fanta',
    montant: 15000,
    date: jour,
  );
  // Une sauvegarde récente : pas de rappel sur l'accueil.
  await t.app.sauvegarde.sauvegarder();
}

void main() {
  testWidgets('captures', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    // Les tests remplacent les ombres par un trait noir.
    debugDisableShadows = false;
    late Telephone t;
    await tester.runAsync(() async {
      await _polices();
      final dossier = await dossierTemporaire();
      t = await Telephone.ouvrir(chemin: '${dossier.path}/c.db');
      await _famille(t);
    });
    await afficher(tester, t);
    Future<void> photo(String nom) => expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/google-play/captures/$nom.png'),
    );

    await photo('1-accueil');
    await toucher(tester, find.text('Enregistrer un paiement'));
    await toucher(tester, find.text('Remplir avec un SMS'));
    // SMS inventé.
    await ecrire(
      tester,
      'sms',
      'Vous avez recu 5000 FCFA de RASMATA KABORE, numero 10000004, le '
          '05/12/2026. Reference: EX261205.0942.A1',
    );
    await toucher(tester, find.text('Lire le SMS'));
    await photo('3-paiement');
    await toucher(tester, find.byType(BackButton));
    await toucher(tester, find.text('Membres'));
    await photo('2-membres');
    await toucher(tester, find.text('Cagnottes'));
    await toucher(tester, find.text('Mariage d’Issa'));
    await photo('4-cagnotte');
    await toucher(tester, find.byType(BackButton));
    await toucher(tester, find.text('Accueil'));
    await toucher(tester, find.text('Partager'));
    await photo('5-tableau');
    await toucher(tester, find.byType(BackButton));
    await toucher(tester, find.text('Rappels'));
    await toucher(tester, find.text('Rasmata Kaboré'));
    await photo('6-rappel');
    debugDisableShadows = true;
  });
}
