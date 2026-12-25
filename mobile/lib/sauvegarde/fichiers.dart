import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

/// Fichiers échangés avec les autres applications du téléphone.
abstract interface class Fichiers {
  /// Ouvre le menu de partage. Rend `false` si la personne l'a fermé.
  Future<bool> partager(String nom, Uint8List octets);

  /// Laisse choisir un fichier. Rend `null` si rien n'est choisi.
  Future<Uint8List?> choisir();
}

class FichiersTelephone implements Fichiers {
  const FichiersTelephone();

  @override
  Future<bool> partager(String nom, Uint8List octets) async {
    final resultat = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(octets, mimeType: 'application/octet-stream')],
        fileNameOverrides: [nom],
      ),
    );
    return resultat.status != ShareResultStatus.dismissed;
  }

  @override
  Future<Uint8List?> choisir() async =>
      (await FilePicker.pickFile())?.readAsBytes();
}
