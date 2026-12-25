import 'package:material_ui/material_ui.dart';

import '../caisse/modeles.dart';
import '../cotifam.dart';
import '../cotisations/bilan.dart';
import '../dates.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../theme.dart';
import 'page_partage.dart';
import 'textes.dart';

/// Situation de la caisse à partager, pour le groupe ou les responsables.
class PageTableau extends StatefulWidget {
  const PageTableau({super.key, required this.app});

  final Cotifam app;

  @override
  State<PageTableau> createState() => _PageTableauState();
}

class _PageTableauState extends State<PageTableau> {
  late final List<Periode> _periodes = widget
      .app
      .registre
      .donnees
      .periodes
      .reversed
      .toList();
  late DateTime? _debut = _periodes.firstOrNull?.debut;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final bilan = Bilan(
      app.registre.donnees,
      app.registre.aujourdhui,
      periode: _periodes.where((p) => p.debut == _debut).firstOrNull,
    );
    return PagePartage(
      titre: 'Partager',
      exterieur: app.exterieur,
      pdf: true,
      avant: [
        if (_periodes.length > 1)
          ChampChoix<DateTime>(
            titre: 'Période',
            valeur: _debut,
            choix: {for (final p in _periodes) p.debut: majuscule(p.nom)},
            changer: (v) => setState(() => _debut = v),
          ),
      ],
      versions: [
        VersionImage(
          nom: 'Groupe',
          fichier: 'cotisations',
          aide: 'Les totaux, sans aucun nom de membre en retard.',
          image: _TableauGroupe(app: app, bilan: bilan),
        ),
        VersionImage(
          nom: 'Responsables',
          fichier: 'cotisations-detail',
          aide: 'Le détail par membre : ne l’envoie pas au groupe.',
          image: _TableauResponsables(app: app, bilan: bilan),
        ),
      ],
      autres: [
        OutlinedButton.icon(
          onPressed: () => tenter(
            context,
            () => app.exterieur.partagerTexte(
              messageGroupe(app.registre.famille, bilan),
            ),
            echec: 'Le partage n’a pas abouti.',
          ),
          icon: const Icon(Icons.chat_outlined),
          label: const Text('Message pour le groupe'),
        ),
      ],
    );
  }
}

class _Titre extends StatelessWidget {
  const _Titre({required this.app, required this.bilan});

  final Cotifam app;
  final Bilan bilan;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Famille ${app.registre.famille.nom}, situation au '
        '${afficherJour(bilan.jour)}',
        style: const TextStyle(color: Couleurs.texteDoux),
      ),
      const SizedBox(height: 4),
      Text(
        majuscule(bilan.periode?.nom ?? 'caisse'),
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: Couleurs.bordeaux,
        ),
      ),
    ],
  );
}

class _TableauGroupe extends StatelessWidget {
  const _TableauGroupe({required this.app, required this.bilan});

  final Cotifam app;
  final Bilan bilan;

  @override
  Widget build(BuildContext context) {
    final d = app.registre.donnees;
    final f = d.famille;
    final ou = depots(f);
    final cagnottes = d.cagnottes.where((c) => c.ouverte);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Titre(app: app, bilan: bilan),
        if (bilan.periode != null) ...[
          const SizedBox(height: 12),
          Text(
            '${bilan.enRegle} '
            '${bilan.enRegle > 1 ? 'membres' : 'membre'} sur '
            '${bilan.cotisants} ${bilan.enRegle > 1 ? 'sont' : 'est'} à jour. '
            'Merci !',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: bilan.cotisants == 0 ? 0 : bilan.enRegle / bilan.cotisants,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: Couleurs.vert,
            backgroundColor: Couleurs.rosePale,
          ),
          const SizedBox(height: 12),
          LigneImage('Attendu', afficherMontant(bilan.attendu)),
          LigneImage('Reçu', afficherMontant(bilan.recu)),
          LigneImage('Dépensé', afficherMontant(bilan.depense)),
        ],
        const Divider(height: 32),
        const Text(
          'Solde de la caisse',
          style: TextStyle(color: Couleurs.texteDoux),
        ),
        Text(
          afficherMontant(d.solde()),
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
        ),
        if (cagnottes.isNotEmpty) ...[
          const Divider(height: 32),
          const Text(
            'Cagnottes en cours',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final c in cagnottes)
            LigneImage(
              c.titre,
              '${afficherMontant(app.cagnottes.bilan(c).recu)} reçus',
            ),
        ],
        if (ou != null) ...[
          const Divider(height: 32),
          Text('Envoyer $ou, au nom ${avecDe(f.tresorier!.nom)}.'),
        ],
      ],
    );
  }
}

class _TableauResponsables extends StatelessWidget {
  const _TableauResponsables({required this.app, required this.bilan});

  final Cotifam app;
  final Bilan bilan;

  @override
  Widget build(BuildContext context) {
    final f = app.registre.famille;
    Widget cellule(String texte, {bool titre = false, bool aDroite = true}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          child: Text(
            texte,
            textAlign: aDroite ? TextAlign.end : TextAlign.start,
            style: TextStyle(
              fontSize: 12,
              color: titre ? Couleurs.texteDoux : null,
              fontWeight: titre ? FontWeight.w600 : null,
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Titre(app: app, bilan: bilan),
        const SizedBox(height: 12),
        Table(
          columnWidths: const {0: FlexColumnWidth(2)},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Couleurs.bordeaux)),
              ),
              children: [
                cellule('Membre', titre: true, aDroite: false),
                cellule('Attendu', titre: true),
                cellule('Reçu', titre: true),
                cellule('Reste total', titre: true),
              ],
            ),
            for (final MapEntry(key: m, value: compte) in bilan.comptes.entries)
              TableRow(
                decoration: BoxDecoration(
                  // La teinte s'ajoute au montant : elle ne porte pas seule
                  // l'information.
                  color: compte.etat.enRegle ? null : Couleurs.rosePale,
                ),
                children: [
                  cellule(
                    f.parPaliers ? '${m.nom} (${m.palier})' : m.nom,
                    aDroite: false,
                  ),
                  ...switch (bilan.ligneEnCours(m)) {
                    null => [cellule('-'), cellule('-')],
                    final l when l.dispense != null => [
                      cellule('Dispensé'),
                      cellule('-'),
                    ],
                    final l => [
                      cellule(afficherMontant(l.du)),
                      cellule(afficherMontant(l.paye)),
                    ],
                  },
                  cellule(
                    compte.avance > 0
                        ? '+${afficherMontant(compte.avance)}'
                        : afficherMontant(compte.reste),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),
        LigneImage('Attendu', afficherMontant(bilan.attendu)),
        LigneImage('Reçu', afficherMontant(bilan.recu)),
        LigneImage('Dépensé', afficherMontant(bilan.depense)),
        LigneImage(
          'Solde de la caisse',
          afficherMontant(app.registre.donnees.solde()),
        ),
        const Text(
          'Reste total : toutes les périodes. Un + indique une avance.',
          style: TextStyle(fontSize: 12, color: Couleurs.texteDoux),
        ),
      ],
    );
  }
}
