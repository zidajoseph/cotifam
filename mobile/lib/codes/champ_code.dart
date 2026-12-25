import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'gestion_codes.dart';

/// Code en chiffres, caché pendant la saisie.
class ChampCode extends StatelessWidget {
  const ChampCode({
    super.key,
    required this.titre,
    required this.controleur,
    this.egalA,
    this.erreur,
    this.valider,
  });

  final String titre;
  final TextEditingController controleur;

  /// Champ qui doit contenir le même code.
  final TextEditingController? egalA;
  final String? erreur;
  final VoidCallback? valider;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controleur,
    obscureText: true,
    keyboardType: TextInputType.number,
    enableSuggestions: false,
    autocorrect: false,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(8),
    ],
    decoration: InputDecoration(
      labelText: titre,
      errorText: erreur,
      errorMaxLines: 3,
    ),
    onFieldSubmitted: valider == null ? null : (_) => valider!(),
    validator: (v) => egalA != null && v != egalA!.text
        ? 'Les deux codes sont différents'
        : GestionCodes.problemeDeCode(v ?? ''),
  );
}
