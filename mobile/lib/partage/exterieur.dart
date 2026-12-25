import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart' hide XFile;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../registre.dart';
import 'textes.dart';

/// Échanges avec les autres applications du téléphone.
abstract interface class Exterieur {
  /// Ouvre le menu de partage. Rend `false` si la personne l'a fermé.
  Future<bool> partager(String nom, Uint8List octets, {String? texte});

  Future<void> partagerTexte(String texte);

  /// Ouvre la conversation WhatsApp avec le message déjà écrit : il reste à
  /// l'envoyer. Rend `false` si rien n'a pu s'ouvrir.
  Future<bool> whatsapp(String numero, String texte);

  /// Ouvre une page web. Rend `false` si rien n'a pu s'ouvrir.
  Future<bool> ouvrirPage(Uri page);

  /// Laisse choisir un fichier. Rend `null` si rien n'est choisi.
  Future<Uint8List?> choisir();

  /// Prend une photo, ou en choisit une déjà prise. Rend `null` si la
  /// personne renonce.
  Future<Uint8List?> photo({required bool appareil});
}

class ExterieurTelephone implements Exterieur {
  const ExterieurTelephone();

  @override
  Future<bool> partager(String nom, Uint8List octets, {String? texte}) async {
    final resultat = await SharePlus.instance.share(
      ShareParams(
        text: texte,
        files: [XFile.fromData(octets, mimeType: _type(nom))],
        fileNameOverrides: [nom],
      ),
    );
    return resultat.status != ShareResultStatus.dismissed;
  }

  @override
  Future<void> partagerTexte(String texte) =>
      SharePlus.instance.share(ShareParams(text: texte));

  @override
  Future<bool> whatsapp(String numero, String texte) => launchUrl(
    lienWhatsapp(numero, texte),
    mode: LaunchMode.externalApplication,
  );

  @override
  Future<bool> ouvrirPage(Uri page) =>
      launchUrl(page, mode: LaunchMode.externalApplication);

  @override
  Future<Uint8List?> choisir() async =>
      (await FilePicker.pickFile())?.readAsBytes();

  @override
  Future<Uint8List?> photo({required bool appareil}) async {
    // Assez pour lire un ticket, assez léger pour la sauvegarde.
    final image = await ImagePicker().pickImage(
      source: appareil ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 70,
    );
    return image?.readAsBytes();
  }

  static String _type(String nom) => switch (nom.split('.').last) {
    'png' => 'image/png',
    'pdf' => 'application/pdf',
    _ => 'application/octet-stream',
  };
}

/// Refuse les envois à une personne qui n'a pas le droit de partager.
class ExterieurControle implements Exterieur {
  const ExterieurControle(this._registre, this._exterieur);

  final Registre _registre;
  final Exterieur _exterieur;

  @override
  Future<bool> partager(String nom, Uint8List octets, {String? texte}) async {
    _registre.exiger(Droit.partager);
    return _exterieur.partager(nom, octets, texte: texte);
  }

  @override
  Future<void> partagerTexte(String texte) async {
    _registre.exiger(Droit.partager);
    await _exterieur.partagerTexte(texte);
  }

  @override
  Future<bool> whatsapp(String numero, String texte) async {
    _registre.exiger(Droit.partager);
    return _exterieur.whatsapp(numero, texte);
  }

  @override
  Future<bool> ouvrirPage(Uri page) => _exterieur.ouvrirPage(page);

  @override
  Future<Uint8List?> choisir() => _exterieur.choisir();

  @override
  Future<Uint8List?> photo({required bool appareil}) =>
      _exterieur.photo(appareil: appareil);
}
