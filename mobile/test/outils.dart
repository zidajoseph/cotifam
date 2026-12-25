import 'dart:io';
import 'dart:typed_data';

import 'package:cotifam/codes/empreintes.dart';
import 'package:cotifam/cotifam.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/partage/exterieur.dart';
import 'package:cotifam/rappels/notifications.dart';
import 'package:cotifam/stockage/stockage_sqlite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Remplace le menu de partage et le choix de fichier du téléphone.
class ExterieurTest implements Exterieur {
  bool accepte = true;
  String? nom;
  Uint8List? octets;

  @override
  Future<bool> partager(String nom, Uint8List octets, {String? texte}) async {
    if (accepte) {
      this.nom = nom;
      this.octets = octets;
    }
    return accepte;
  }

  @override
  Future<Uint8List?> choisir() async => octets;

  /// Messages ouverts : le numéro, `null` pour le menu de partage, et le texte.
  final List<(String?, String)> messages = [];
  bool avecWhatsapp = true;

  @override
  Future<void> partagerTexte(String texte) async => messages.add((null, texte));

  @override
  Future<bool> whatsapp(String numero, String texte) async {
    if (avecWhatsapp) messages.add((numero, texte));
    return avecWhatsapp;
  }

  Uri? page;

  @override
  Future<bool> ouvrirPage(Uri page) async {
    this.page = page;
    return true;
  }

  Uint8List? image;

  @override
  Future<Uint8List?> photo({required bool appareil}) async => image;
}

/// Garde les notifications prévues au lieu de les programmer.
class NotificationsTest implements Notifications {
  bool accepte = true;
  List<Avis> avis = const [];

  @override
  Future<bool> autoriser() async => accepte;

  @override
  Future<void> programmer(List<Avis> avis) async => this.avis = avis;
}

/// Téléphone de test, avec une vraie base SQLite et une horloge réglable.
class Telephone {
  Telephone._(this.stockage, this.exterieur, this._temps, this._chemin);

  final StockageSqlite stockage;
  final ExterieurTest exterieur;
  final List<DateTime> _temps;
  final notifications = NotificationsTest();
  final String _chemin;
  late final app = Cotifam(
    stockage,
    exterieur: exterieur,
    notifications: notifications,
    // Un calcul léger, sans fil séparé : les tests d'écran ne l'attendent pas.
    empreintes: const Empreintes(memoire: 8, aPart: false),
    horloge: () => _temps.first,
  );

  DateTime get maintenant => _temps.first;
  set maintenant(DateTime valeur) => _temps.first = valeur;

  static Future<Telephone> ouvrir({
    String? chemin,
    ExterieurTest? exterieur,
    DateTime? maintenant,
  }) async {
    sqfliteFfiInit();
    final t = Telephone._(
      await StockageSqlite.ouvrir(
        fabrique: databaseFactoryFfiNoIsolate,
        chemin: chemin ?? inMemoryDatabasePath,
      ),
      exterieur ?? ExterieurTest(),
      [maintenant ?? DateTime(2026, 12, 5, 9)],
      chemin ?? inMemoryDatabasePath,
    );
    addTearDown(t.stockage.fermer);
    await t.app.ouvrir();
    return t;
  }

  /// Fait échouer toute écriture dans une table. Avec l'historique, plus aucun
  /// changement ne passe.
  Future<void> casserLaBase([String table = 'historique']) async {
    final base = await databaseFactoryFfiNoIsolate.openDatabase(
      _chemin,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    await base.execute(
      'CREATE TRIGGER panne BEFORE INSERT ON $table '
      "BEGIN SELECT RAISE(ABORT, 'panne'); END",
    );
    await base.close();
  }

  /// Avance le temps, comme si on rouvrait l'application ce jour-là.
  Future<void> allerAu(int annee, int mois, int jour) async {
    maintenant = DateTime(annee, mois, jour, 9);
    await app.ouvrir();
  }

  Future<void> creer({
    String nom = 'Sawadogo',
    String monNom = 'Aminata Sawadogo',
    Map<String, int> paliers = const {'A': 10000, 'B': 5000, 'C': 2000},
    int rythme = 1,
    int? jourEcheance,
    bool caisse = true,
  }) => app.famille.creer(
    nom: nom,
    monNom: monNom,
    jeGardeLaCaisse: caisse,
    paliers: paliers,
    rythme: rythme,
    jourEcheance: jourEcheance,
  );

  Future<Membre> ajouter(
    String nom, {
    String palier = 'A',
    List<String> numeros = const [],
    bool tresorier = false,
    DateTime? cotiseDepuis,
  }) async {
    await app.famille.enregistrerMembre(
      Membre(
        id: nouvelId(),
        nom: nom,
        palier: palier,
        tresorier: tresorier,
        cotiseDepuis: cotiseDepuis,
        numeros: [for (final n in numeros) Numero(n)],
      ),
    );
    return membre(nom);
  }

  Membre membre(String nom) =>
      app.registre.famille.membres.firstWhere((m) => m.nom == nom);

  Future<List<String>> textes() async => [
    for (final e in await app.registre.historique()) e.texte,
  ];
}

/// Dossier temporaire, effacé à la fin du test.
Future<Directory> dossierTemporaire() async {
  final dossier = await Directory.systemTemp.createTemp('cotifam');
  addTearDown(() => dossier.delete(recursive: true));
  return dossier;
}

/// Remplace les espaces insécables, pour écrire les textes attendus.
String simple(String texte) => texte.replaceAll('\u00a0', ' ');
