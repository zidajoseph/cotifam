import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'gestion_famille.dart';

String? champObligatoire(String? valeur) =>
    (valeur ?? '').trim().isEmpty ? 'À remplir' : null;

/// Affiche un message en bas de l'écran, à la place du précédent.
void annoncer(ScaffoldMessengerState messages, String texte) => messages
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(texte)));

/// Lance un enregistrement et affiche le message si une règle le refuse.
/// Rend `true` si tout s'est bien passé.
Future<bool> tenter(
  BuildContext context,
  Future<void> Function() action, {
  String echec = 'L’enregistrement a échoué. Rien n’a été modifié.',
}) async {
  final messages = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } on RegleFamille catch (e) {
    annoncer(messages, e.message);
  } catch (_) {
    annoncer(messages, echec);
  }
  return false;
}

/// Montants mensuels des paliers, à placer dans un `Form`.
class ChampsPaliers extends StatelessWidget {
  const ChampsPaliers({super.key, required this.controleurs});

  final Map<String, TextEditingController> controleurs;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final MapEntry(key: code, value: controleur)
            in controleurs.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextFormField(
              key: ValueKey('palier-$code'),
              controller: controleur,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: InputDecoration(
                labelText: 'Palier $code',
                suffixText: 'F par mois',
              ),
              validator: champObligatoire,
            ),
          ),
      ],
    );
  }
}

Map<String, int> lirePaliers(Map<String, TextEditingController> controleurs) =>
    {
      for (final MapEntry(key: code, value: controleur) in controleurs.entries)
        code: int.parse(controleur.text),
    };
