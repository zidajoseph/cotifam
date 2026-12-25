import 'package:material_ui/material_ui.dart';

import '../dates.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import 'gestion_cotisations.dart';

/// Cotisation en cours de saisie : montants, rythme et échéance.
class SaisieCotisation {
  SaisieCotisation({
    required int unique,
    required Map<String, int> paliers,
    required this.premierMois,
    this.parPaliers = false,
    this.rythme = 1,
    this.jourEcheance,
  }) : unique = TextEditingController(text: ecrireMontant(unique)),
       paliers = {
         for (final code in ['A', 'B', 'C'])
           code: TextEditingController(text: ecrireMontant(paliers[code])),
       };

  SaisieCotisation.depuis(Famille f)
    : this(
        unique: f.paliers.values.first,
        paliers: f.paliers,
        parPaliers: f.parPaliers,
        premierMois: f.premierMois,
        rythme: f.rythme,
        jourEcheance: f.jourEcheance,
      );

  final TextEditingController unique;
  final Map<String, TextEditingController> paliers;
  bool parPaliers;
  DateTime premierMois;
  int rythme;
  int? jourEcheance;

  /// À lire après la validation du formulaire.
  Map<String, int> lireMontants() => parPaliers
      ? {
          for (final MapEntry(key: code, value: champ) in paliers.entries)
            code: lireMontant(champ.text),
        }
      : {'A': lireMontant(unique.text)};

  void liberer() {
    unique.dispose();
    for (final champ in paliers.values) {
      champ.dispose();
    }
  }
}

/// Choix de la cotisation : d'abord un montant mensuel pour tous, puis des
/// options.
class ChampsCotisation extends StatefulWidget {
  const ChampsCotisation({
    super.key,
    required this.saisie,
    required this.aujourdhui,
    this.avecPremierMois = true,
  });

  final SaisieCotisation saisie;
  final DateTime aujourdhui;
  final bool avecPremierMois;

  @override
  State<ChampsCotisation> createState() => _ChampsCotisationState();
}

class _ChampsCotisationState extends State<ChampsCotisation> {
  @override
  Widget build(BuildContext context) {
    final saisie = widget.saisie;
    final suffixe = switch (saisie.rythme) {
      1 => 'F par mois',
      12 => 'F par an',
      final n => 'F pour $n mois',
    };
    final ceMois = moisDe(widget.aujourdhui);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (!saisie.parPaliers)
          ChampMontant(
            key: const ValueKey('cotisation'),
            titre: 'Montant par personne',
            controleur: saisie.unique,
            suffixe: suffixe,
          ),
        Interrupteur(
          titre: 'Cotisation par paliers',
          aide: 'Trois montants, à attribuer à chacun selon ses moyens.',
          valeur: saisie.parPaliers,
          changer: (v) => setState(() => saisie.parPaliers = v),
        ),
        if (saisie.parPaliers)
          for (final MapEntry(key: code, value: champ)
              in saisie.paliers.entries)
            ChampMontant(
              key: ValueKey('palier-$code'),
              titre: 'Palier $code',
              controleur: champ,
              suffixe: suffixe,
            ),
        ChampChoix<int>(
          titre: 'Rythme',
          valeur: saisie.rythme,
          choix: {
            for (final n in [1, 3, 6, 12]) n: afficherRythme(n),
          },
          changer: (v) => setState(() => saisie.rythme = v!),
        ),
        ChampChoix<int>(
          titre: 'À payer au plus tard',
          valeur: saisie.jourEcheance ?? 0,
          choix: {
            0: 'Le dernier jour du mois',
            for (var j = 1; j <= 28; j++) j: j == 1 ? 'Le 1er' : 'Le $j',
          },
          changer: (v) =>
              setState(() => saisie.jourEcheance = v == 0 ? null : v),
        ),
        if (saisie.rythme > 1)
          const Text('L’échéance tombe dans le dernier mois de la période.'),
        if (widget.avecPremierMois)
          ChampChoix<DateTime>(
            titre: 'Première cotisation',
            valeur: saisie.premierMois,
            choix: {
              for (final m in {
                for (var i = -24; i <= 12; i++) ajouterMois(ceMois, i),
                saisie.premierMois,
              })
                m: majuscule(afficherMois(m)),
            },
            changer: (v) => setState(() => saisie.premierMois = v!),
          ),
      ],
    );
  }
}
