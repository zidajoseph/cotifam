import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';

import '../stockage/stockage.dart';

/// Le fichier est protégé et le mot de passe manque ou ne convient pas.
class MotDePasseRefuse implements Exception {
  const MotDePasseRefuse();
}

/// Contenu d'un fichier de sauvegarde.
class Sauvegarde {
  const Sauvegarde({required this.quand, required this.base});

  final DateTime quand;
  final Uint8List base;
}

// Forme du fichier : la signature, la version du format, 1 si le contenu est
// chiffré, puis le contenu. Le contenu est un ZIP avec la date et la base.
// Chiffré, il est précédé d'un sel et d'un nonce, et suivi d'un code de
// contrôle. Les réglages du chiffrement sont fixés par la version du format.
final _signature = ascii.encode('COTIFAM');
const _format = 1;
const _tailleEntete = 9;
const _tailleSel = 16;
const _tailleNonce = 12;
const _tailleControle = 16;
const _nomDate = 'sauvegarde.json';
const _nomBase = 'cotifam.db';

final _aes = AesGcm.with256bits();

Future<SecretKey> _cle(String motDePasse, List<int> sel) => Argon2id(
  memory: 19456,
  iterations: 2,
  parallelism: 1,
  hashLength: 32,
).deriveKeyFromPassword(password: motDePasse, nonce: sel);

Future<Uint8List> ecrireSauvegarde(
  Sauvegarde sauvegarde, {
  String? motDePasse,
}) async {
  final archive = Archive()
    ..addFile(
      ArchiveFile.string(
        _nomDate,
        jsonEncode({'quand': sauvegarde.quand.toUtc().toIso8601String()}),
      ),
    )
    ..addFile(ArchiveFile.bytes(_nomBase, sauvegarde.base));
  final contenu = ZipEncoder().encodeBytes(archive);
  final entete = [..._signature, _format, motDePasse == null ? 0 : 1];
  if (motDePasse == null) return Uint8List.fromList([...entete, ...contenu]);

  // Le calcul de la clé est volontairement lent : il ne doit pas figer l'écran.
  return Isolate.run(() async {
    final sel = SecretKeyData.random(length: _tailleSel).bytes;
    final boite = await _aes.encrypt(
      contenu,
      secretKey: await _cle(motDePasse, sel),
      aad: entete,
    );
    return Uint8List.fromList([...entete, ...sel, ...boite.concatenation()]);
  });
}

bool _reconnue(Uint8List octets) {
  if (octets.length <= _tailleEntete) return false;
  for (final (i, octet) in _signature.indexed) {
    if (octets[i] != octet) return false;
  }
  return true;
}

bool sauvegardeProtegee(Uint8List octets) =>
    _reconnue(octets) && octets[_tailleEntete - 1] == 1;

/// Lance [SauvegardeIllisible], [SauvegardeTropRecente] ou
/// [MotDePasseRefuse] si le fichier ne peut pas être lu.
Future<Sauvegarde> lireSauvegarde(
  Uint8List octets, {
  String? motDePasse,
}) async {
  if (!_reconnue(octets)) throw const SauvegardeIllisible();
  if (octets[_signature.length] > _format) throw const SauvegardeTropRecente();
  var contenu = Uint8List.sublistView(octets, _tailleEntete);
  if (sauvegardeProtegee(octets)) {
    if (motDePasse == null) throw const MotDePasseRefuse();
    if (contenu.length < _tailleSel + _tailleNonce + _tailleControle) {
      throw const SauvegardeIllisible();
    }
    contenu = await Isolate.run(() async {
      try {
        final clair = await _aes.decrypt(
          SecretBox.fromConcatenation(
            Uint8List.sublistView(octets, _tailleEntete + _tailleSel),
            nonceLength: _tailleNonce,
            macLength: _tailleControle,
          ),
          secretKey: await _cle(
            motDePasse,
            octets.sublist(_tailleEntete, _tailleEntete + _tailleSel),
          ),
          aad: octets.sublist(0, _tailleEntete),
        );
        return Uint8List.fromList(clair);
      } on SecretBoxAuthenticationError {
        throw const MotDePasseRefuse();
      }
    });
  }
  try {
    final archive = ZipDecoder().decodeBytes(contenu, verify: true);
    final date = jsonDecode(
      utf8.decode(archive.findFile(_nomDate)!.readBytes()!),
    ) as Map<String, Object?>;
    return Sauvegarde(
      quand: DateTime.parse(date['quand']! as String),
      base: archive.findFile(_nomBase)!.readBytes()!,
    );
  } catch (_) {
    // Fichier abîmé : l'erreur précise n'aiderait pas la personne.
    throw const SauvegardeIllisible();
  }
}
