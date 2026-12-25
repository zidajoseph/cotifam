import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart' hide XFile;
import 'package:share_plus/share_plus.dart';

/// Fichiers échangés avec les autres applications du téléphone.
abstract interface class Fichiers {
  /// Ouvre le menu de partage. Rend `false` si la personne l'a fermé.
  Future<bool> partager(String nom, Uint8List octets, {String? texte});

  /// Laisse choisir un fichier. Rend `null` si rien n'est choisi.
  Future<Uint8List?> choisir();

  /// Prend une photo, ou en choisit une déjà prise. Rend `null` si la
  /// personne renonce.
  Future<Uint8List?> photo({required bool appareil});
}

class FichiersTelephone implements Fichiers {
  const FichiersTelephone();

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
