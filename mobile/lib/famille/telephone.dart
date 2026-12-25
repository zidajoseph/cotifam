/// Remet un numéro saisi à la main sous une forme unique, ou rend `null`
/// s'il est incomplet.
///
/// Un numéro du Burkina Faso garde ses 8 chiffres, sans indicatif. Un numéro
/// étranger doit commencer par `+` ou `00` et garde son indicatif.
String? normaliserNumero(String saisie) {
  final texte = saisie.trim();
  if (!RegExp(r'^\+?[\d\s.\-()]+$').hasMatch(texte)) return null;
  var chiffres = texte.replaceAll(RegExp(r'\D'), '');
  final international = texte.startsWith('+') || chiffres.startsWith('00');
  if (!international) {
    if (chiffres.length == 11 && chiffres.startsWith('226')) {
      chiffres = chiffres.substring(3);
    }
    return chiffres.length == 8 ? chiffres : null;
  }
  if (!texte.startsWith('+')) chiffres = chiffres.substring(2);
  if (chiffres.startsWith('226')) {
    return chiffres.length == 11 ? chiffres.substring(3) : null;
  }
  return chiffres.length >= 8 && chiffres.length <= 15 ? '+$chiffres' : null;
}

/// Indicatifs de deux chiffres. `1` et `7` n'en ont qu'un, les autres trois.
final _indicatifDeux = RegExp(
  '^(2[07]|3[0-469]|4[013-9]|5[1-8]|6[0-6]|8[1246]|9[0-58])',
);

int _longueurIndicatif(String chiffres) {
  if (RegExp('^[17]').hasMatch(chiffres)) return 1;
  return _indicatifDeux.hasMatch(chiffres) ? 2 : 3;
}

/// Groupe les chiffres par deux. Un chiffre isolé se place au début, comme
/// dans `6 00 00 00 08`, ou à la fin pendant la saisie d'un numéro local.
List<String> _parDeux(String chiffres, {required bool isoleAuDebut}) {
  final debut = isoleAuDebut ? chiffres.length % 2 : 0;
  return [
    if (debut == 1) chiffres[0],
    for (var i = debut; i < chiffres.length; i += 2)
      chiffres.substring(i, i + 2 > chiffres.length ? i + 1 : i + 2),
  ];
}

/// Espace un numéro, complet ou en cours de saisie : `76 00 00 01`,
/// `+33 6 00 00 00 08`.
String afficherNumero(String numero) {
  final texte = numero.trim();
  final chiffres = texte.replaceAll(RegExp(r'\D'), '');
  if (texte.startsWith('+')) {
    final n = _longueurIndicatif(chiffres);
    if (chiffres.length <= n) return '+$chiffres';
    return [
      '+${chiffres.substring(0, n)}',
      ..._parDeux(chiffres.substring(n), isoleAuDebut: true),
    ].join('\u00a0');
  }
  if (chiffres.length > 8 && chiffres.startsWith('226')) {
    return [
      '226',
      ..._parDeux(chiffres.substring(3), isoleAuDebut: false),
    ].join('\u00a0');
  }
  return _parDeux(chiffres, isoleAuDebut: false).join('\u00a0');
}
