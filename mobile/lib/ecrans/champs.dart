import 'package:material_ui/material_ui.dart';

import '../caisse/gestion_caisse.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import 'formats_saisie.dart';

String? champObligatoire(String? valeur) =>
    (valeur ?? '').trim().isEmpty ? 'À remplir' : null;

int lireMontant(String texte) =>
    int.tryParse(texte.replaceAll(RegExp(r'\D'), '')) ?? 0;

String ecrireMontant(int? montant) =>
    montant == null || montant == 0 ? '' : espacerMilliers('$montant');

class ChampTexte extends StatelessWidget {
  const ChampTexte({
    super.key,
    required this.titre,
    required this.controleur,
    this.facultatif = false,
    this.aide,
    this.majuscules = TextCapitalization.sentences,
  });

  final String titre;
  final TextEditingController controleur;
  final bool facultatif;
  final String? aide;
  final TextCapitalization majuscules;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controleur,
    textCapitalization: majuscules,
    decoration: InputDecoration(
      labelText: facultatif ? '$titre (facultatif)' : titre,
      helperText: aide,
      helperMaxLines: 3,
    ),
    validator: facultatif ? null : champObligatoire,
  );
}

class ChampMontant extends StatelessWidget {
  const ChampMontant({
    super.key,
    required this.titre,
    required this.controleur,
    this.suffixe = 'F',
    this.facultatif = false,
    this.aide,
  });

  final String titre;
  final TextEditingController controleur;
  final String suffixe;
  final bool facultatif;
  final String? aide;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controleur,
    keyboardType: TextInputType.number,
    inputFormatters: [FormatMontant()],
    decoration: InputDecoration(
      labelText: facultatif ? '$titre (facultatif)' : titre,
      suffixText: suffixe,
      helperText: aide,
      helperMaxLines: 3,
    ),
    validator: (v) =>
        !facultatif && lireMontant(v ?? '') == 0 ? 'À remplir' : null,
  );
}

/// Liste de choix. Un choix peut valoir `null`.
class ChampChoix<T> extends StatelessWidget {
  const ChampChoix({
    super.key,
    required this.titre,
    required this.valeur,
    required this.choix,
    required this.changer,
    this.obligatoire = false,
  });

  final String titre;
  final T? valeur;
  final Map<T, String> choix;
  final ValueChanged<T?> changer;
  final bool obligatoire;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: valeur,
    isExpanded: true,
    decoration: InputDecoration(labelText: titre),
    items: [
      for (final MapEntry(key: valeur, value: texte) in choix.entries)
        DropdownMenuItem(
          value: valeur,
          child: Text(texte, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: changer,
    validator: (v) => obligatoire && v == null ? 'À choisir' : null,
  );
}

class ChampJour extends StatelessWidget {
  const ChampJour({
    super.key,
    required this.titre,
    required this.jour,
    required this.changer,
    required this.premier,
    required this.dernier,
    this.effacer,
  });

  final String titre;
  final DateTime? jour;
  final ValueChanged<DateTime> changer;
  final DateTime premier;
  final DateTime dernier;

  /// Présent si le jour est facultatif.
  final VoidCallback? effacer;

  Future<void> _choisir(BuildContext context) async {
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final initial = jour ?? dernier;
    final choisi = await showDatePicker(
      context: context,
      initialDate: local(
        initial.isAfter(dernier)
            ? dernier
            : initial.isBefore(premier)
            ? premier
            : initial,
      ),
      firstDate: local(premier),
      lastDate: local(dernier),
    );
    if (choisi != null) changer(jourDe(choisi));
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _choisir(context),
    borderRadius: BorderRadius.circular(4),
    child: InputDecorator(
      isEmpty: jour == null,
      decoration: InputDecoration(
        labelText: effacer == null ? titre : '$titre (facultatif)',
        suffixIcon: jour != null && effacer != null
            ? IconButton(
                onPressed: effacer,
                tooltip: 'Effacer la date',
                icon: const Icon(Icons.close),
              )
            : const Icon(Icons.calendar_today_outlined),
      ),
      child: jour == null ? null : Text(afficherJour(jour!)),
    ),
  );
}

/// Où se trouve l'argent : un numéro de dépôt ou les espèces.
class ChampPoche extends StatelessWidget {
  const ChampPoche({
    super.key,
    required this.titre,
    required this.famille,
    required this.poches,
    required this.numero,
    required this.changer,
  });

  final String titre;
  final Famille famille;
  final List<String?> poches;
  final String? numero;
  final ValueChanged<String?> changer;

  // Une liste de choix ne distingue pas `null` de « rien » : les espèces y
  // sont une valeur vide.
  @override
  Widget build(BuildContext context) => ChampChoix<String>(
    titre: titre,
    valeur: numero ?? '',
    choix: {
      for (final p in {...poches, numero}) p ?? '': nommerPoche(famille, p),
    },
    changer: (v) => changer(v == '' ? null : v),
  );
}
