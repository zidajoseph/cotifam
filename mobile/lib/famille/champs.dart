import 'package:material_ui/material_ui.dart';

import 'formats_saisie.dart';
import 'gestion_famille.dart';
import 'modeles.dart';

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

/// Cotisation en cours de saisie : un montant pour tous, ou des paliers.
class SaisieCotisation {
  SaisieCotisation({
    required int unique,
    Map<String, int?> paliers = const {},
    this.parPaliers = false,
  }) : unique = _champ(unique),
       paliers = {
         for (final code in ['A', 'B', 'C']) code: _champ(paliers[code]),
       };

  SaisieCotisation.depuis(Famille famille)
    : this(
        unique: famille.paliers.values.first,
        paliers: famille.paliers,
        parPaliers: famille.parPaliers,
      );

  final TextEditingController unique;
  final Map<String, TextEditingController> paliers;
  bool parPaliers;

  static TextEditingController _champ(int? montant) => TextEditingController(
    text: montant == null ? '' : espacerMilliers('$montant'),
  );

  /// À lire après la validation du formulaire.
  Map<String, int> lire() => parPaliers
      ? {
          for (final MapEntry(key: code, value: champ) in paliers.entries)
            code: _montant(champ.text),
        }
      : {'A': _montant(unique.text)};

  void liberer() {
    unique.dispose();
    for (final champ in paliers.values) {
      champ.dispose();
    }
  }
}

int _montant(String texte) =>
    int.tryParse(texte.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Choix de la cotisation mensuelle, à placer dans un `Form`.
class ChampsCotisation extends StatefulWidget {
  const ChampsCotisation({super.key, required this.saisie});

  final SaisieCotisation saisie;

  @override
  State<ChampsCotisation> createState() => _ChampsCotisationState();
}

class _ChampsCotisationState extends State<ChampsCotisation> {
  @override
  Widget build(BuildContext context) {
    final saisie = widget.saisie;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!saisie.parPaliers)
          _ChampMontant(
            key: const ValueKey('cotisation'),
            titre: 'Montant par personne',
            controleur: saisie.unique,
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Cotisation par paliers'),
          subtitle: const Text(
            'Trois montants, à attribuer à chacun selon ses moyens.',
          ),
          value: saisie.parPaliers,
          onChanged: (v) => setState(() => saisie.parPaliers = v),
        ),
        if (saisie.parPaliers)
          for (final MapEntry(key: code, value: champ)
              in saisie.paliers.entries)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _ChampMontant(
                key: ValueKey('palier-$code'),
                titre: 'Palier $code',
                controleur: champ,
              ),
            ),
      ],
    );
  }
}

class _ChampMontant extends StatelessWidget {
  const _ChampMontant({
    super.key,
    required this.titre,
    required this.controleur,
  });

  final String titre;
  final TextEditingController controleur;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controleur,
    keyboardType: TextInputType.number,
    inputFormatters: [FormatMontant()],
    decoration: InputDecoration(labelText: titre, suffixText: 'F par mois'),
    validator: (v) => _montant(v ?? '') == 0 ? 'À remplir' : null,
  );
}
