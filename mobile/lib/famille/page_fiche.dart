import 'package:material_ui/material_ui.dart';

import '../caisse/ligne_operation.dart';
import '../caisse/modeles.dart';
import '../cotifam.dart';
import '../cotisations/calculs.dart';
import '../cotisations/page_paiement.dart';
import '../cotisations/page_situation.dart';
import '../dates.dart';
import '../ecrans/formulaire.dart';
import '../partage/page_rappels.dart';
import '../partage/textes.dart';
import '../registre.dart';
import '../theme.dart';
import 'modeles.dart';
import 'page_membre.dart';
import 'telephone.dart';

/// `En retard de 5 000 F`, `À jour, 10 000 F d’avance`…
String decrireCompte(Compte c) => switch (c.etat) {
  Etat.enRetard => 'En retard de ${afficherMontant(c.retard)}',
  Etat.partiel => 'Reste ${afficherMontant(c.reste)} à payer',
  Etat.aPayer => '${afficherMontant(c.reste)} à payer',
  Etat.enAvance => 'À jour, ${afficherMontant(c.avance)} d’avance',
  Etat.dispense => 'Dispensé',
  Etat.aJour => 'À jour',
};

Color couleurEtat(Etat etat) => switch (etat) {
  Etat.enRetard => Couleurs.alerte,
  Etat.partiel || Etat.aPayer => Couleurs.bordeaux,
  _ => Couleurs.vert,
};

/// Situation d'un membre : ce qu'il doit, ce qu'il a payé.
class PageFiche extends StatelessWidget {
  const PageFiche({super.key, required this.app, required this.membreId});

  final Cotifam app;
  final String membreId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.registre,
    builder: (context, _) {
      final d = app.registre.donnees;
      final m = d.famille.membre(membreId);
      final compte = d.compte(m, app.registre.aujourdhui);
      final caisse = app.registre.peut(Droit.tenirCaisse);
      final jusqua = m.dispenseJusqua;
      final dispense =
          jusqua != null && app.registre.aujourdhui.isBefore(jusqua);
      final paiements = [
        for (final o in d.principales(null, corrigees: true))
          if (o.type == TypeOperation.cotisation && o.membreId == m.id) o,
      ];
      return PageSimple(
        titre: m.nom,
        enfants: [
          Text(
            decrireCompte(compte),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: couleurEtat(compte.etat)),
          ),
          if (dispense)
            Text(
              jusqua.year == 9999
                  ? 'Dispensé sans date de fin : ${m.dispenseMotif}'
                  : 'Dispensé jusqu’à fin '
                        '${afficherMois(ajouterMois(jusqua, -1))} : '
                        '${m.dispenseMotif}',
            ),
          if (caisse)
            FilledButton.icon(
              onPressed: () =>
                  ouvrir<void>(context, PagePaiement(app: app, membre: m)),
              icon: const Icon(Icons.add),
              label: const Text('Enregistrer un paiement'),
            ),
          if (!compte.etat.enRegle && app.registre.peut(Droit.partager))
            OutlinedButton.icon(
              onPressed: () => ouvrir<bool>(
                context,
                PageRappel(
                  app: app,
                  rappel: (
                    membre: m,
                    situation: decrireCompte(compte),
                    texte: rappelCotisation(d.famille, m, compte),
                  ),
                ),
              ),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('Envoyer un rappel'),
            ),
          const TitreSection('Périodes'),
          if (compte.lignes.isEmpty)
            const Text('Aucune période commencée.')
          else
            Column(
              children: [
                for (final l in compte.lignes.reversed)
                  LigneDetail(
                    l.periode == null
                        ? 'Avant Cotifam'
                        : majuscule(l.periode!.nom),
                    l.dispense != null
                        ? 'Dispensé'
                        : l.reste == 0
                        ? 'Payé, ${afficherMontant(l.du)}'
                        : '${afficherMontant(l.paye)} sur '
                              '${afficherMontant(l.du)}',
                    couleur: l.enRetard(app.registre.aujourdhui)
                        ? Couleurs.alerte
                        : null,
                  ),
              ],
            ),
          const TitreSection('Paiements'),
          if (paiements.isEmpty) const Text('Aucun paiement enregistré.'),
          for (final o in paiements)
            LigneOperation(app: app, operation: o, titre: o.type.titre),
          const TitreSection('Numéros'),
          if (m.numeros.isEmpty) const Text('Aucun numéro enregistré.'),
          for (final n in m.numeros)
            Text(
              n.service == null
                  ? afficherNumero(n.valeur)
                  : '${afficherNumero(n.valeur)}, ${n.service}',
            ),
          const SizedBox.shrink(),
          if (caisse && !dispense)
            OutlinedButton(
              onPressed: () =>
                  ouvrir<void>(context, PageDispense(app: app, membre: m)),
              child: const Text('Dispenser de cotisation'),
            ),
          if (caisse && dispense)
            OutlinedButton(
              onPressed: () =>
                  tenter(context, () => app.cotisations.leverDispense(m)),
              child: const Text('Lever la dispense'),
            ),
          if (caisse)
            OutlinedButton(
              onPressed: () =>
                  ouvrir<void>(context, PageReport(app: app, membre: m)),
              child: const Text('Situation avant Cotifam'),
            ),
          if (app.registre.peut(Droit.administrer))
            OutlinedButton(
              onPressed: () =>
                  ouvrir<void>(context, PageMembre(app: app, membre: m)),
              child: const Text('Modifier la fiche'),
            ),
        ],
      );
    },
  );
}
