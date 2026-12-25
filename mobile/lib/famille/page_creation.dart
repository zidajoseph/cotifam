import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../cotisations/champs_cotisation.dart';
import '../dates.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';

class PageCreation extends StatefulWidget {
  const PageCreation({super.key, required this.app});

  final Cotifam app;

  @override
  State<PageCreation> createState() => _PageCreationState();
}

class _PageCreationState extends State<PageCreation> {
  final _nom = TextEditingController();
  final _monNom = TextEditingController();
  late final _cotisation = SaisieCotisation(
    unique: 5000,
    paliers: {'A': 10000, 'B': 5000, 'C': 2000},
    premierMois: moisDe(widget.app.registre.aujourdhui),
  );
  bool _caisse = false;

  @override
  void dispose() {
    _nom.dispose();
    _monNom.dispose();
    _cotisation.liberer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: 'Créer ma famille',
    bouton: 'Créer la famille',
    enregistrer: () => widget.app.famille.creer(
      nom: _nom.text,
      monNom: _monNom.text,
      jeGardeLaCaisse: _caisse,
      paliers: _cotisation.lireMontants(),
      rythme: _cotisation.rythme,
      jourEcheance: _cotisation.jourEcheance,
      premierMois: _cotisation.premierMois,
    ),
    champs: [
      ChampTexte(
        key: const ValueKey('nom-famille'),
        titre: 'Nom de la famille',
        controleur: _nom,
        majuscules: TextCapitalization.words,
      ),
      ChampTexte(
        key: const ValueKey('mon-nom'),
        titre: 'Ton prénom et ton nom',
        controleur: _monNom,
        majuscules: TextCapitalization.words,
      ),
      Interrupteur(
        titre: 'Je garde la caisse',
        aide: 'Tu pourras confier la caisse à quelqu’un d’autre.',
        valeur: _caisse,
        changer: (v) => setState(() => _caisse = v),
      ),
      const TitreSection('Cotisation mensuelle'),
      ChampsCotisation(
        saisie: _cotisation,
        aujourdhui: widget.app.registre.aujourdhui,
      ),
    ],
  );
}
