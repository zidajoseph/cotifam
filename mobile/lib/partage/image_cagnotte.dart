import 'package:material_ui/material_ui.dart';

import '../cagnottes/modeles.dart';
import '../caisse/modeles.dart';
import '../cotifam.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import '../theme.dart';
import 'page_partage.dart';

/// Bilan d'une cagnotte à partager, sans noms ou avec le détail.
class PagePartageCagnotte extends StatelessWidget {
  const PagePartageCagnotte({
    super.key,
    required this.app,
    required this.cagnotte,
  });

  final Cotifam app;
  final Cagnotte cagnotte;

  @override
  Widget build(BuildContext context) => PagePartage(
    titre: 'Bilan',
    exterieur: app.exterieur,
    pdf: true,
    versions: [
      VersionImage(
        nom: 'Groupe',
        fichier: 'cagnotte',
        aide: 'Les totaux, sans dire qui a donné ni combien.',
        image: _Bilan(app: app, cagnotte: cagnotte, detail: false),
      ),
      VersionImage(
        nom: 'Responsables',
        fichier: 'cagnotte-detail',
        aide: 'Avec les noms et les montants : ne l’envoie pas au groupe.',
        image: _Bilan(app: app, cagnotte: cagnotte, detail: true),
      ),
    ],
  );
}

class _Bilan extends StatelessWidget {
  const _Bilan({
    required this.app,
    required this.cagnotte,
    required this.detail,
  });

  final Cotifam app;
  final Cagnotte cagnotte;
  final bool detail;

  @override
  Widget build(BuildContext context) {
    final bilan = app.cagnottes.bilan(cagnotte);
    final d = app.registre.donnees;
    final donateurs = bilan.donateurs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Famille ${d.famille.nom}, ${d.evenement(cagnotte.evenementId).nom}, '
          'le ${afficherJour(app.registre.aujourdhui)}',
          style: const TextStyle(color: Couleurs.texteDoux),
        ),
        const SizedBox(height: 8),
        Text(
          cagnotte.titre,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: Couleurs.bordeaux,
          ),
        ),
        Text(
          donateurs > 1
              ? '$donateurs personnes ont participé. Merci !'
              : '$donateurs personne a participé.',
        ),
        const Divider(height: 32),
        LigneImage('Reçu', afficherMontant(bilan.recu)),
        if (bilan.cible case final cible?)
          LigneImage('Objectif', afficherMontant(cible)),
        LigneImage('Dépensé', afficherMontant(bilan.depense)),
        if (cagnotte.ouverte)
          LigneImage('Disponible', afficherMontant(bilan.solde)),
        if (bilan.remis > 0)
          LigneImage(
            'Remis à la personne concernée',
            afficherMontant(bilan.remis),
          ),
        if (bilan.verse > 0)
          LigneImage('Versé dans la caisse', afficherMontant(bilan.verse)),
        if (bilan.verse < 0)
          LigneImage('Couvert par la caisse', afficherMontant(-bilan.verse)),
        for (final (titre, lignes) in [
          (
            'Dépenses',
            [
              for (final o in bilan.operations)
                if (o.type == TypeOperation.depense)
                  (o.motif!, afficherMontant(-o.montant)),
            ],
          ),
          if (detail)
            (
              'Participants',
              [
                for (final p in bilan.participants)
                  (
                    p.membre.nom,
                    p.attendu == null
                        ? afficherMontant(p.paye)
                        : '${afficherMontant(p.paye)} sur '
                              '${afficherMontant(p.attendu!)}',
                  ),
                for (final o in bilan.externes)
                  ('${o.tiers}, hors famille', afficherMontant(o.montant)),
              ],
            ),
        ])
          if (lignes.isNotEmpty) ...[
            const Divider(height: 32),
            Text(titre, style: const TextStyle(fontWeight: FontWeight.w700)),
            for (final (nom, montant) in lignes) LigneImage(nom, montant),
          ],
      ],
    );
  }
}
