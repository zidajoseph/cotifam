import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cotifam/cagnottes/modeles.dart';
import 'package:cotifam/cotisations/bilan.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/partage/page_partage.dart';
import 'package:cotifam/partage/page_rappels.dart';
import 'package:cotifam/partage/textes.dart';
import 'package:flutter_test/flutter_test.dart';

import 'outils.dart';

void main() {
  late Telephone t;
  final jour = DateTime.utc(2026, 12, 5);

  setUp(() async {
    t = await Telephone.ouvrir();
    await t.creer(jourEcheance: 10);
    await t.app.famille.enregistrerMembre(
      t
          .membre('Aminata Sawadogo')
          .copie(
            numeros: const [
              Numero('76000001', service: 'Orange Money'),
              Numero('70000001', service: 'Moov Money'),
              Numero('65000001'),
            ],
          ),
    );
    await t.ajouter('Rasmata Kaboré', palier: 'B', numeros: ['70000004']);
  });

  Future<void> payer(String nom, int montant) => t.app.caisse.recevoir(
    membreId: t.membre(nom).id,
    montant: montant,
    date: jour,
  );

  test('le lien ouvre la bonne conversation avec tout le texte', () {
    final lien = lienWhatsapp('76000001', 'Reste 5 000 F & merci + à toi\nBye');
    expect(
      '$lien',
      'https://wa.me/22676000001?text=Reste%205%20000%20F%20%26%20merci%20%2B'
          '%20%C3%A0%20toi%0ABye',
    );
    expect(lienWhatsapp('+33600000008', 'a').path, '/33600000008');
  });

  test('le rappel donne le montant, les périodes et les dépôts', () async {
    await payer('Aminata Sawadogo', 10000);
    await payer('Rasmata Kaboré', 3000);
    expect(
      rappelsCotisation(t.app).single.texte,
      'Bonjour Rasmata,\n'
      'Pour la cotisation de la famille Sawadogo, il reste 2 000 F à payer.\n'
      'C’est pour décembre 2026.\n'
      'Date limite : 10/12/2026.\n'
      'Tu peux envoyer au 76 00 00 01 (Orange Money) ou au 70 00 00 01 '
      '(Moov Money), au nom d’Aminata Sawadogo.\n'
      'Merci !',
    );
    await t.allerAu(2027, 1, 12);
    final rappels = rappelsCotisation(t.app);
    expect(rappels.map((r) => r.membre.prenom), ['Aminata', 'Rasmata']);
    expect(rappels.last.texte, contains('- décembre 2026 : 2 000 F\n'));
    expect(rappels.last.texte, contains('- janvier 2027 : 5 000 F\n'));
    expect(rappels.last.texte, isNot(contains('Date limite')));
  });

  test('sans numéro de dépôt, le rappel renvoie vers la personne', () async {
    await t.app.famille.enregistrerMembre(
      t.membre('Aminata Sawadogo').copie(numeros: const []),
    );
    expect(
      rappelsCotisation(t.app).last.texte,
      contains('Tu peux voir avec Aminata Sawadogo.'),
    );
  });

  test('le message du groupe ne nomme personne en retard', () async {
    await payer('Aminata Sawadogo', 10000);
    await t.allerAu(2026, 12, 15);
    final texte = messageGroupe(t.app.registre.famille, t.app.bilan);
    expect(texte, contains('1 sur 2 à jour'));
    expect(texte, contains('La date limite était le 10/12/2026'));
    expect(texte, isNot(contains('Rasmata')));
    await payer('Rasmata Kaboré', 5000);
    expect(
      messageGroupe(t.app.registre.famille, t.app.bilan),
      endsWith('Tout le monde est à jour. Merci à tous !'),
    );
  });

  test('le bilan d’une période passée reste juste', () async {
    await payer('Rasmata Kaboré', 5000);
    await t.allerAu(2027, 1, 12);
    final d = t.app.registre.donnees;
    final bilan = Bilan(
      d,
      t.app.registre.aujourdhui,
      periode: d.periodes.first,
    );
    expect((bilan.attendu, bilan.recu, bilan.enRegle), (15000, 5000, 1));
    expect(t.app.bilan.recu, 0);
  });

  test('relancer pour une cagnotte', () async {
    final c = await t.app.cagnottes.enregistrer(
      titre: 'Mariage d’Issa',
      evenementId: 'mariage',
      limite: DateTime.utc(2027, 1, 15),
      participation: Participation.fixe,
      montants: {'A': 3000},
      participants: {t.membre('Rasmata Kaboré').id},
    );
    final texte = rappelsCagnotte(t.app, c.id).single.texte;
    expect(texte, contains('se cotise : Mariage d’Issa.'));
    expect(texte, contains('Ta participation : 3 000 F.'));
    expect(texte, contains('Date limite : 15/01/2027.'));
    await t.app.caisse.recevoir(
      membreId: t.membre('Rasmata Kaboré').id,
      cagnotteId: c.id,
      montant: 3000,
      date: jour,
    );
    expect(rappelsCagnotte(t.app, c.id), isEmpty);
  });

  test('le PDF contient l’image entière', () async {
    final enregistreur = ui.PictureRecorder();
    ui.Canvas(enregistreur).drawPaint(ui.Paint());
    final image = await enregistreur.endRecording().toImage(40, 80);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final pdf = await mettreEnPdf(png!.buffer.asUint8List());
    final texte = latin1.decode(Uint8List.fromList(pdf));
    expect(texte, startsWith('%PDF'));
    expect(texte, contains(RegExp(r'/MediaBox\s*\[0 0 595 1190\]')));
  });

  group('notifications', () {
    List<String> prevues() => [
      for (final a in t.notifications.avis)
        '${a.quand.day}/${a.quand.month}/${a.quand.year} ${a.texte}',
    ];

    Future<void> activer() async {
      expect(await t.app.avis.changer(actifs: true), isTrue);
      await pumpEventQueue();
    }

    test('rien sans activation, ni sans autorisation', () async {
      await pumpEventQueue();
      expect(prevues(), isEmpty);
      t.notifications.accepte = false;
      expect(await t.app.avis.changer(actifs: true), isFalse);
      expect(t.app.avis.actifs, isFalse);
    });

    test('avant et après la limite, à 9 heures du téléphone', () async {
      await activer();
      expect(t.notifications.avis.first.quand, DateTime(2026, 12, 7, 9));
      expect(prevues().take(3), [
        '7/12/2026 Date limite le 10/12/2026. 2 personnes n’ont pas fini de '
            'payer.',
        '11/12/2026 La date limite est passée. 2 personnes n’ont pas fini de '
            'payer. Les rappels sont prêts.',
        '7/1/2027 Date limite le 10/01/2027. Regarde qui n’a pas encore payé.',
      ]);
      expect(prevues().length, lessThan(30));
    });

    test('elles suivent les paiements et s’arrêtent', () async {
      await activer();
      await payer('Aminata Sawadogo', 10000);
      await pumpEventQueue();
      expect(prevues().first, contains('Une personne n’a pas fini'));
      await payer('Rasmata Kaboré', 5000);
      await pumpEventQueue();
      expect(prevues().first, startsWith('7/1/2027'));
      await t.app.avis.changer(actifs: false);
      await pumpEventQueue();
      expect(prevues(), isEmpty);
    });

    test('la date limite d’une cagnotte compte aussi', () async {
      await activer();
      await t.app.cagnottes.enregistrer(
        titre: 'Baptême',
        evenementId: 'naissance',
        limite: DateTime.utc(2026, 12, 20),
        participation: Participation.libre,
        participants: {t.membre('Rasmata Kaboré').id},
      );
      await pumpEventQueue();
      expect(
        t.notifications.avis
            .where((a) => a.titre == 'Cagnotte Baptême')
            .map((a) => a.quand),
        [DateTime(2026, 12, 17, 9), DateTime(2026, 12, 21, 9)],
      );
    });
  });
}
