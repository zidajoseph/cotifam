import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../cotisations/bilan.dart';
import '../cotisations/calculs.dart';
import '../ecrans/formulaire.dart';
import '../theme.dart';
import 'modeles.dart';
import 'page_fiche.dart';

/// Liste des membres et de leur situation.
class PageFamille extends StatelessWidget {
  const PageFamille({
    super.key,
    required this.app,
    required this.aRelancer,
    required this.filtrer,
  });

  final Cotifam app;

  /// Ne montre que ceux qui ont encore quelque chose à payer.
  final bool aRelancer;
  final ValueChanged<bool> filtrer;

  @override
  Widget build(BuildContext context) {
    final bilan = app.bilan;
    final famille = app.registre.famille;
    final tous = bilan.comptes.entries.toList();
    final restants = tous.where((e) => !e.value.etat.enRegle).toList();
    final sansNumero = famille.actifs.where((m) => m.numeros.isEmpty).length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              TitreSection(
                tous.length == 1 ? '1 membre' : '${tous.length} membres',
              ),
              if (sansNumero > 0)
                Text(
                  sansNumero == 1
                      ? 'Il manque un numéro.'
                      : 'Il manque le numéro de $sansNumero membres.',
                ),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Tous'),
                    selected: !aRelancer,
                    onSelected: (_) => filtrer(false),
                  ),
                  ChoiceChip(
                    label: Text('Reste à payer (${restants.length})'),
                    selected: aRelancer,
                    onSelected: (_) => filtrer(true),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (aRelancer && restants.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Tout le monde a payé.'),
          ),
        for (final MapEntry(key: m, value: compte)
            in aRelancer ? restants : tous)
          _LigneMembre(
            membre: m,
            compte: compte,
            bilan: bilan,
            parPaliers: famille.parPaliers,
            ouvrir: () =>
                ouvrir<void>(context, PageFiche(app: app, membreId: m.id)),
          ),
      ],
    );
  }
}

class _LigneMembre extends StatelessWidget {
  const _LigneMembre({
    required this.membre,
    required this.compte,
    required this.bilan,
    required this.parPaliers,
    required this.ouvrir,
  });

  final Membre membre;
  final Compte compte;
  final Bilan bilan;
  final bool parPaliers;
  final VoidCallback ouvrir;

  @override
  Widget build(BuildContext context) {
    final roles = [
      if (membre.admin) 'administre la famille',
      if (membre.tresorier) 'garde la caisse',
    ].join(' et ');
    final ligne = bilan.ligneEnCours(membre);
    return ListTile(
      onTap: ouvrir,
      leading: CircleAvatar(
        backgroundColor: Couleurs.rosePale,
        foregroundColor: Couleurs.bordeaux,
        child: Text(parPaliers ? membre.palier : membre.nom.characters.first),
      ),
      title: Text(membre.nom),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            decrireCompte(compte),
            style: TextStyle(color: couleurEtat(compte.etat)),
          ),
          if (membre.numeros.isEmpty) const Text('Numéro à ajouter'),
          if (roles.isNotEmpty)
            Text('${roles[0].toUpperCase()}${roles.substring(1)}'),
        ],
      ),
      trailing: ligne == null || ligne.dispense != null
          ? null
          : Text(afficherMontant(ligne.du)),
    );
  }
}
