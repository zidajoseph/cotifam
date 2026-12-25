import 'package:material_ui/material_ui.dart';

import '../caisse/gestion_caisse.dart';
import '../caisse/ligne_operation.dart';
import '../caisse/page_deplacement.dart';
import '../caisse/page_depense.dart';
import '../caisse/page_solde_depart.dart';
import '../cotifam.dart';
import '../cotisations/bilan.dart';
import '../cotisations/page_paiement.dart';
import '../dates.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../partage/page_rappels.dart';
import '../partage/page_tableau.dart';
import '../registre.dart';
import '../sauvegarde/page_sauvegarde.dart';
import '../theme.dart';

class TableauDeBord extends StatelessWidget {
  const TableauDeBord({
    super.key,
    required this.app,
    required this.voirRestants,
  });

  final Cotifam app;

  /// Montre les membres qui n'ont pas fini de payer.
  final VoidCallback voirRestants;

  @override
  Widget build(BuildContext context) {
    final d = app.registre.donnees;
    final operations = d.principales(null);
    final poches = {
      for (final p in app.caisse.poches)
        if ((d.poches[p] ?? 0) != 0) p: d.poches[p]!,
    };
    final cagnottes = d.cagnottes.fold(0, (t, c) => t + d.solde(c.id));
    final caisse = app.registre.peut(Droit.tenirCaisse);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        ListenableBuilder(
          listenable: app.sauvegarde,
          builder: (context, _) =>
              app.sauvegarde.aRappeler && app.registre.peut(Droit.partager)
              ? _RappelSauvegarde(app: app)
              : const SizedBox.shrink(),
        ),
        Text(
          'Solde de la caisse',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          afficherMontant(d.solde()),
          style: Theme.of(context).textTheme.displaySmall
              ?.copyWith(color: Couleurs.bordeaux, fontWeight: FontWeight.w700),
        ),
        Text(
          d.famille.tresorier == null
              ? 'Personne ne garde la caisse. Choisis quelqu’un dans Membres.'
              : 'Fonds gardés par ${d.famille.tresorier!.nom}',
        ),
        if (caisse) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => ouvrir<void>(context, PagePaiement(app: app)),
            icon: const Icon(Icons.add),
            label: const Text('Enregistrer un paiement'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => ouvrir<void>(context, PageDepense(app: app)),
                child: const Text('Dépense'),
              ),
              OutlinedButton(
                onPressed: () =>
                    ouvrir<void>(context, PageDeplacement(app: app)),
                child: const Text('Déplacer de l’argent'),
              ),
              if (operations.isEmpty)
                OutlinedButton(
                  onPressed: () =>
                      ouvrir<void>(context, PageSoldeDepart(app: app)),
                  child: const Text('Solde de départ'),
                ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        _Periode(bilan: app.bilan, voirRestants: voirRestants),
        if (app.registre.peut(Droit.partager)) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => ouvrir<void>(context, PageTableau(app: app)),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Partager'),
              ),
              OutlinedButton.icon(
                onPressed: () => ouvrir<void>(context, PageRappels(app: app)),
                icon: const Icon(Icons.chat_outlined),
                label: const Text('Rappels'),
              ),
            ],
          ),
        ],
        if (poches.isNotEmpty) ...[
          const SizedBox(height: 24),
          const TitreSection('Où est l’argent'),
          if (cagnottes != 0)
            Text('Dont ${afficherMontant(cagnottes)} pour les cagnottes.'),
          for (final MapEntry(key: numero, value: solde) in poches.entries)
            LigneDetail(nommerPoche(d.famille, numero), afficherMontant(solde)),
        ],
        if (operations.isNotEmpty) ...[
          const SizedBox(height: 24),
          const TitreSection('Dernières opérations'),
          for (final o in operations.take(5))
            LigneOperation(app: app, operation: o),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => ouvrir<void>(context, PageOperations(app: app)),
              child: const Text('Voir toutes les opérations'),
            ),
          ),
        ],
      ],
    );
  }
}

class _Periode extends StatelessWidget {
  const _Periode({required this.bilan, required this.voirRestants});

  final Bilan bilan;
  final VoidCallback voirRestants;

  @override
  Widget build(BuildContext context) {
    final p = bilan.periode;
    if (p == null) return const Text('La première cotisation est à venir.');
    final retards = bilan.enRetard.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitreSection(majuscule(p.nom)),
        Text('À payer au plus tard le ${afficherJour(p.limite)}'),
        const SizedBox(height: 12),
        Text(
          '${bilan.enRegle} sur ${bilan.cotisants} à jour',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: bilan.cotisants == 0 ? 0 : bilan.enRegle / bilan.cotisants,
            minHeight: 10,
            borderRadius: BorderRadius.circular(5),
            color: Couleurs.vert,
            backgroundColor: Couleurs.rosePale,
          ),
        ),
        const SizedBox(height: 8),
        LigneDetail('Attendu', afficherMontant(bilan.attendu)),
        LigneDetail('Reçu', afficherMontant(bilan.recu)),
        LigneDetail('Reste à recevoir', afficherMontant(bilan.reste)),
        LigneDetail('Dépensé', afficherMontant(bilan.depense)),
        if (retards > 0)
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: voirRestants,
            textColor: Couleurs.alerte,
            title: Text(
              retards == 1
                  ? '1 membre en retard'
                  : '$retards membres en retard',
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
      ],
    );
  }
}

class _RappelSauvegarde extends StatelessWidget {
  const _RappelSauvegarde({required this.app});

  final Cotifam app;

  @override
  Widget build(BuildContext context) {
    final derniere = app.sauvegarde.derniere;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Couleurs.rosePale,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () =>
              ouvrir<void>(context, PageSauvegarde(sauvegarde: app.sauvegarde)),
          textColor: Couleurs.encre,
          iconColor: Couleurs.bordeaux,
          leading: const Icon(Icons.save_outlined),
          title: Text(
            derniere == null
                ? 'Aucune sauvegarde pour le moment'
                : 'Dernière sauvegarde le ${afficherDate(derniere)}',
          ),
          subtitle: const Text(
            'Si le téléphone est perdu, les données le sont aussi. '
            'Sauvegarder maintenant.',
          ),
        ),
      ),
    );
  }
}
