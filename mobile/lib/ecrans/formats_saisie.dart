import 'package:flutter/services.dart';

import '../famille/modeles.dart';
import '../famille/telephone.dart';

/// Refait la mise en forme à chaque frappe, sans déplacer le curseur par
/// rapport aux chiffres.
TextEditingValue _reformer(
  TextEditingValue saisie,
  RegExp garde,
  String Function(String) former,
) {
  final texte = former(saisie.text);
  final curseur = saisie.selection.end < 0
      ? saisie.text.length
      : saisie.selection.end;
  var reste = garde.allMatches(saisie.text.substring(0, curseur)).length;
  var position = 0;
  while (position < texte.length && reste > 0) {
    if (garde.hasMatch(texte[position])) reste--;
    position++;
  }
  return TextEditingValue(
    text: texte,
    selection: TextSelection.collapsed(offset: position),
  );
}

/// Espace un numéro de téléphone pendant la saisie.
class FormatNumero extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final chiffres = newValue.text.replaceAll(RegExp(r'\D'), '');
    // Quinze chiffres au plus dans le monde, et deux de plus avec `00`.
    if (chiffres.length > 17) return oldValue;
    return _reformer(newValue, RegExp(r'[\d+]'), afficherNumero);
  }
}

/// Sépare les milliers d'un montant pendant la saisie : `10 000`.
class FormatMontant extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final chiffres = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (chiffres.length > 9) return oldValue;
    return _reformer(newValue, RegExp(r'\d'), espacerMilliers);
  }
}
