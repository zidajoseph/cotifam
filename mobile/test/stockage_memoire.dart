import 'dart:typed_data';

import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/sauvegarde/fichiers.dart';
import 'package:cotifam/stockage/stockage.dart';

/// Remplace la base du téléphone dans les tests d'écrans.
class StockageMemoire implements Stockage {
  Famille? famille;
  final entrees = <Entree>[];
  bool enPanne = false;

  /// Familles exportées. Une copie contient le rang de sa famille ici.
  final copies = <Famille>[];
  DateTime? _derniere;
  int _entreesSauvees = 0;

  @override
  Future<Famille?> charger() async => famille;

  @override
  Future<void> enregistrer(Famille famille, List<Entree> entrees) async {
    if (enPanne) throw StateError('stockage plein');
    this.famille = famille;
    this.entrees.addAll(entrees);
  }

  @override
  Future<List<Entree>> historique(String familleId) async =>
      entrees.reversed.toList();

  @override
  Future<Uint8List> exporter() async {
    copies.add(famille!);
    return Uint8List.fromList([copies.length - 1]);
  }

  @override
  Future<Famille> examiner(Uint8List copie) async => copies[copie.single];

  @override
  Future<void> remplacer(Uint8List copie) async =>
      famille = copies[copie.single];

  @override
  Future<EtatSauvegarde> etatSauvegarde() async =>
      (derniere: _derniere, change: entrees.length > _entreesSauvees);

  @override
  Future<void> noterSauvegarde(DateTime quand) async {
    _derniere = quand;
    _entreesSauvees = entrees.length;
  }
}

/// Remplace le menu de partage et le choix de fichier du téléphone.
class FichiersTest implements Fichiers {
  bool accepte = true;
  String? nom;
  Uint8List? octets;

  @override
  Future<bool> partager(String nom, Uint8List octets) async {
    if (accepte) {
      this.nom = nom;
      this.octets = octets;
    }
    return accepte;
  }

  @override
  Future<Uint8List?> choisir() async => octets;
}
