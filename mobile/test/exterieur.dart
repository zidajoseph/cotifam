import 'dart:typed_data';

import 'package:cotifam/partage/exterieur.dart';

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
