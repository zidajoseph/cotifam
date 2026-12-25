import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat, PictureRecorder;

import 'package:cotifam/codes/empreintes.dart';
import 'package:cotifam/cotifam.dart';
import 'package:cotifam/main.dart';
import 'package:cotifam/partage/exterieur.dart';
import 'package:cotifam/rappels/notifications.dart';
import 'package:cotifam/stockage/stockage_sqlite.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as chemins;
import 'package:sqflite/sqflite.dart';

import '../test/exterieur.dart';
import '../test/grande_famille.dart';

/// Parcours sur un vrai système Android, lancé par
/// `.github/scripts/essai-android.sh`. La base, les notifications et le calcul
/// des codes sont ceux de l'application. Le menu de partage est remplacé, sauf
/// dans le dernier essai.
void main() {
  // Dessine tout, comme en vrai, même pendant les attentes.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  final exterieur = ExterieurTest();
  late StockageSqlite stockage;
  late Cotifam app;

  Future<String> chemin(String nom) async =>
      chemins.join(await getDatabasesPath(), nom);

  Future<void> effacer(String nom) async =>
      databaseFactory.deleteDatabase(await chemin(nom));

  /// Ouvre l'application comme un nouveau démarrage.
  Future<void> demarrer(WidgetTester tester, String base) async {
    stockage = await StockageSqlite.ouvrir(chemin: await chemin(base));
    app = Cotifam(stockage, exterieur: exterieur);
    await app.ouvrir();
    await tester.pumpWidget(CotifamApp(key: UniqueKey(), app: app));
    await tester.pumpAndSettle();
  }

  testWidgets('premiers pas, argent, sauvegarde et codes', (tester) async {
    for (final base in ['a.db', 'b.db']) {
      await effacer(base);
    }
    await demarrer(tester, 'a.db');
    await capturer(tester, '01-accueil-vide');

    // Le vrai clavier ne doit pas cacher le champ.
    await toucher(tester, find.text('Créer ma famille'));
    await tester.tap(champ('cotisation'));
    await capturer(tester, '02-clavier');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // À partir d'ici, le test écrit à la place du clavier.
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    await ecrire(tester, 'nom-famille', 'Sawadogo');
    await ecrire(tester, 'mon-nom', 'Aminata Sawadogo');
    await toucher(tester, find.text('Je garde la caisse'));
    await ecrire(tester, 'cotisation', '5000');
    await toucher(tester, find.text('Créer la famille'));
    await voir(tester, find.text('Famille Sawadogo'));

    await toucher(tester, find.text('Enregistrer un paiement'));
    await toucher(tester, find.text('Remplir avec un SMS'));
    await ecrire(
      tester,
      'sms',
      'Vous avez recu 5000 FCFA de AMINATA SAWADOGO. Ref: EX261204.0942.A1',
    );
    await toucher(tester, find.text('Lire le SMS'));
    await toucher(tester, find.text('Enregistrer le paiement'));
    await voir(tester, find.text('Partager un reçu'));
    await toucher(tester, find.text('Partager un reçu'));
    await toucher(tester, find.text('Partager l’image'));
    await attendre(tester, () => exterieur.nom == 'recu-cotifam.png');
    await verifierImage(exterieur.octets!);
    await capturer(tester, '03-recu');
    await retour(tester);
    await retour(tester);

    await toucher(tester, find.text('Dépense'));
    await ecrire(tester, 'montant', '2000');
    await ecrire(tester, 'motif', 'Chaises');
    await ecrire(tester, 'beneficiaire', 'Le loueur');
    await toucher(tester, find.text('Enregistrer la dépense'));
    await attendre(tester, () => app.registre.donnees.actives.length == 2);
    expect(app.registre.donnees.solde(), 3000);
    await voir(tester, find.text('Partager'));

    await toucher(tester, find.text('Partager'));
    await capturer(tester, '04-tableau');
    await toucher(tester, find.text('Partager en PDF'));
    await attendre(tester, () => exterieur.nom == 'cotisations.pdf');
    expect(exterieur.octets!.sublist(0, 4), '%PDF'.codeUnits);
    await retour(tester);

    // Fermer, rouvrir : tout est encore là.
    await stockage.fermer();
    await demarrer(tester, 'a.db');
    expect(find.text('Famille Sawadogo'), findsOneWidget);
    expect(app.registre.donnees.solde(), 3000);
    await capturer(tester, '05-apres-reouverture');

    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Sauvegarde'));
    await toucher(tester, find.text('Protéger par un mot de passe'));
    await ecrire(tester, 'mot-de-passe', 'karité-2026');
    await ecrire(tester, 'confirmation', 'karité-2026');
    await toucher(tester, find.text('Sauvegarder'));
    await attendre(tester, () => exterieur.nom!.endsWith('.cotifam'));
    await stockage.fermer();

    // Un autre téléphone, vide.
    await demarrer(tester, 'b.db');
    await toucher(tester, find.text('Restaurer une sauvegarde'));
    await voir(tester, champ('mot-de-passe'));
    await ecrire(tester, 'mot-de-passe', 'karité-2026');
    await toucher(tester, find.text('Ouvrir'));
    await voir(tester, find.text('Restaurer cette famille'));
    await capturer(tester, '06-restauration');
    await toucher(tester, find.text('Restaurer cette famille'));
    await voir(tester, find.text('Famille Sawadogo'));
    expect(app.registre.donnees.solde(), 3000);

    await toucher(tester, find.text('Plus'));
    await toucher(tester, find.text('Codes d’accès'));
    await toucher(tester, find.text('Aminata Sawadogo'));
    await ecrire(tester, 'nouveau-code', '1111');
    await ecrire(tester, 'encore-code', '1111');
    await toucher(tester, find.text('Créer le code'));
    await voir(tester, champ('code-secours'));
    await toucher(tester, find.text('C’est noté'));
    await retour(tester);
    await toucher(tester, find.byTooltip('Verrouiller'));
    await voir(tester, find.text('Qui ouvre Cotifam ?'));
    await toucher(tester, find.text('Aminata Sawadogo'));
    await ecrire(tester, 'code', '9999');
    await toucher(tester, find.text('Ouvrir'));
    await voir(tester, find.text('Ce n’est pas le bon code.'));
    await capturer(tester, '07-verrou');
    await ecrire(tester, 'code', '1111');
    await toucher(tester, find.text('Ouvrir'));
    await voir(tester, find.byTooltip('Verrouiller'));
    await stockage.fermer();
  });

  testWidgets('mesures', (tester) async {
    const empreintes = Empreintes();
    final empreinte = await empreintes.creer('1234');
    await mesurer(
      'vérifier un code',
      () async => expect(await empreintes.verifier('1234', empreinte), isTrue),
    );

    await effacer('grande.db');
    stockage = await StockageSqlite.ouvrir(chemin: await chemin('grande.db'));
    app = Cotifam(stockage, exterieur: exterieur);
    await mesurer(
      'écrire 60 membres sur 5 ans',
      () => remplirGrandeFamille(app),
    );
    await stockage.fermer();
    await mesurer(
      'ouvrir 60 membres sur 5 ans',
      () => demarrer(tester, 'grande.db'),
    );
    expect(app.bilan.enRegle, 59);

    await toucher(tester, find.text('Partager'));
    await toucher(tester, find.text('Responsables'));
    exterieur.nom = null;
    await mesurer('image de 60 membres', () async {
      await toucher(tester, find.text('Partager l’image'));
      await attendre(tester, () => exterieur.nom != null);
    });
    await verifierImage(exterieur.octets!);
    await capturer(tester, '08-grande-famille');
    await stockage.fermer();
  });

  testWidgets('notifications', (tester) async {
    final notifications = NotificationsTelephone();
    // Le script donne l'autorisation à la place de la personne.
    await operateur(tester, 'autoriser');
    expect(await notifications.autoriser(), isTrue);
    Avis avis(Duration delai, String titre) => Avis(
      quand: DateTime.now().add(delai),
      titre: titre,
      texte: 'Date limite le 31/12/2026. Regarde qui n’a pas encore payé.',
    );
    await notifications.programmer([
      avis(const Duration(seconds: 5), 'Cotisation, décembre 2026'),
      avis(const Duration(days: 30), 'Cotisation, janvier 2027'),
    ]);
    final greffon = FlutterLocalNotificationsPlugin();
    expect(await greffon.pendingNotificationRequests(), hasLength(2));

    // Android peut la retarder un peu.
    final fin = DateTime.now().add(const Duration(minutes: 4));
    while ((await greffon.getActiveNotifications()).isEmpty) {
      expect(DateTime.now().isBefore(fin), isTrue, reason: 'jamais arrivée');
      await tester.pump(const Duration(seconds: 1));
    }
    await operateur(tester, 'volet');
    await capturer(tester, '09-notification');
    await operateur(tester, 'retour');
    await notifications.programmer([
      avis(const Duration(days: 30), 'Cotisation, janvier 2027'),
    ]);
    expect(await greffon.pendingNotificationRequests(), hasLength(1));
    await notifications.programmer(const []);
    expect(await greffon.pendingNotificationRequests(), isEmpty);
  });

  testWidgets('le vrai menu de partage', (tester) async {
    final partage = const ExterieurTelephone().partager(
      'recu-cotifam.png',
      await _imageRouge(),
      texte: 'Essai',
    );
    await capturer(tester, '10-menu-de-partage');
    await operateur(tester, 'retour');
    // Le menu fermé compte comme un abandon, sauf si Android a déjà ouvert la
    // seule application possible.
    expect(await partage, const bool.fromEnvironment('PARTAGE_DIRECT'));
  }, skip: !Platform.isAndroid);
}

Finder champ(String cle) => find.byKey(ValueKey(cle));

/// Demande un geste au script, qui lit le journal du téléphone.
Future<void> operateur(WidgetTester tester, String geste) async {
  await tester.pump(const Duration(seconds: 3));
  // ignore: avoid_print
  print('ESSAI $geste');
  await tester.pump(const Duration(seconds: 4));
}

Future<void> capturer(WidgetTester tester, String nom) =>
    operateur(tester, 'capture $nom');

Future<void> mesurer(String quoi, Future<void> Function() action) async {
  final duree = Stopwatch()..start();
  await action();
  // ignore: avoid_print
  print('ESSAI mesure $quoi : ${duree.elapsedMilliseconds} ms');
}

/// Laisse le téléphone travailler jusqu'à ce que [pret] soit vrai.
Future<void> attendre(WidgetTester tester, bool Function() pret) async {
  final fin = DateTime.now().add(const Duration(minutes: 1));
  while (!pret()) {
    if (DateTime.now().isAfter(fin)) fail('Trop long.');
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

Future<void> voir(WidgetTester tester, Finder cible) async {
  try {
    await attendre(tester, () => cible.evaluate().isNotEmpty);
  } on TestFailure {
    fail('Jamais affiché : ${cible.describeMatch(Plurality.one)}');
  }
}

Future<void> toucher(WidgetTester tester, Finder cible) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final liste = find.byType(Scrollable);
  if (cible.evaluate().isEmpty && liste.evaluate().isNotEmpty) {
    try {
      await tester.scrollUntilVisible(cible, 100, scrollable: liste.last);
    } on StateError {
      // Pas dans la page : peut-être pas encore affiché.
    }
  }
  await voir(tester, cible);
  await tester.ensureVisible(cible.last);
  await tester.pumpAndSettle();
  await tester.tap(cible.last);
  await tester.pumpAndSettle();
}

Future<void> ecrire(WidgetTester tester, String cle, String texte) async {
  await voir(tester, champ(cle));
  await tester.ensureVisible(champ(cle));
  await tester.enterText(champ(cle), texte);
  await tester.pumpAndSettle();
}

Future<void> retour(WidgetTester tester) =>
    toucher(tester, find.byType(BackButton));

Future<void> verifierImage(Uint8List octets) async {
  final image = await decodeImageFromList(octets);
  expect(image.width, greaterThan(300));
  expect(image.height, lessThanOrEqualTo(4096));
}

Future<Uint8List> _imageRouge() async {
  final dessin = PictureRecorder();
  Canvas(dessin).drawColor(Colors.red, BlendMode.src);
  final image = await dessin.endRecording().toImage(64, 64);
  final octets = await image.toByteData(format: ImageByteFormat.png);
  return octets!.buffer.asUint8List();
}
