import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../cotisations/champs_cotisation.dart';
import '../ecrans/formulaire.dart';

/// Montants, rythme et échéance de la cotisation.
class PageCotisation extends StatefulWidget {
  const PageCotisation({super.key, required this.app});

  final Cotifam app;

  @override
  State<PageCotisation> createState() => _PageCotisationState();
}

class _PageCotisationState extends State<PageCotisation> {
  late final _saisie = SaisieCotisation.depuis(widget.app.registre.famille);
  bool _desMaintenant = false;

  @override
  void dispose() {
    _saisie.liberer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cotisations = widget.app.cotisations;
    final libre = cotisations.rienDePaye;
    final enCours = cotisations.periodeEnCours;
    return PageFormulaire(
      titre: 'Cotisation',
      bouton: 'Enregistrer',
      enregistrer: () => cotisations.regler(
        paliers: _saisie.lireMontants(),
        premierMois: _saisie.premierMois,
        rythme: _saisie.rythme,
        jourEcheance: _saisie.jourEcheance,
        desMaintenant: _desMaintenant,
      ),
      champs: [
        ChampsCotisation(
          saisie: _saisie,
          aujourdhui: widget.app.registre.aujourdhui,
          avecPremierMois: libre,
        ),
        if (!widget.app.registre.famille.parPaliers)
          const Text(
            'Avec les paliers, tout le monde commence au palier A. Change '
            'ensuite chacun sur sa fiche.',
          ),
        if (!libre && enCours != null) ...[
          Text(
            'Des paiements existent déjà : le changement s’applique à partir '
            '${cotisations.prochaine.nomApresDe}.',
          ),
          Interrupteur(
            titre: 'Montants valables dès ${enCours.nom}',
            valeur: _desMaintenant,
            changer: (v) => setState(() => _desMaintenant = v),
          ),
        ],
      ],
    );
  }
}
