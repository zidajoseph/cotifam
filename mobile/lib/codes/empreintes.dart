import 'dart:convert';
import 'dart:isolate';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';

/// Transforme un code en empreinte : elle permet de le vérifier, jamais de le
/// relire. Le calcul est volontairement lent.
class Empreintes {
  const Empreintes({this.memoire = 19456, this.aPart = true});

  final int memoire;

  /// Calcule hors du fil de l'écran, pour ne pas le figer.
  final bool aPart;

  Future<String> creer(String code) async {
    final sel = SecretKeyData.random(length: 16).bytes;
    return [
      '$memoire',
      base64Encode(sel),
      base64Encode(await _calculer(code, sel, memoire)),
    ].join(r'$');
  }

  Future<bool> verifier(String code, String empreinte) async {
    // L'empreinte garde son réglage : il pourra changer dans une version future.
    final [memoire, sel, attendu] = empreinte.split(r'$');
    final obtenu = await _calculer(code, base64Decode(sel), int.parse(memoire));
    return constantTimeBytesEquality.equals(obtenu, base64Decode(attendu));
  }

  Future<List<int>> _calculer(String code, List<int> sel, int memoire) => aPart
      ? Isolate.run(() => _argon2(code, sel, memoire))
      : _argon2(code, sel, memoire);
}

Future<List<int>> _argon2(String code, List<int> sel, int memoire) async {
  final cle = await Argon2id(
    memory: memoire,
    iterations: 2,
    parallelism: 1,
    hashLength: 32,
  ).deriveKeyFromPassword(password: code, nonce: sel);
  return cle.extractBytes();
}
