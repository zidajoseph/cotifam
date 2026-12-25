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

/// Espace les chiffres d'un numéro burkinabè : `76 00 00 01`.
String afficherNumero(String numero) {
  if (!RegExp(r'^\d{8}$').hasMatch(numero)) return numero;
  return [for (var i = 0; i < 8; i += 2) numero.substring(i, i + 2)]
      .join('\u00a0');
}
