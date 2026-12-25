import 'package:material_ui/material_ui.dart';

import '../caisse/ligne_operation.dart';
import '../caisse/page_depense.dart';
import '../cotifam.dart';
import '../cotisations/page_paiement.dart';
import '../dates.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../partage/image_cagnotte.dart';
import '../partage/page_rappels.dart';
import '../registre.dart';
import '../theme.dart';
import 'modeles.dart';
import 'page_cagnotte_modifier.dart';
import 'page_cagnottes.dart';

/// Suivi d'une cagnotte, jusqu'à sa clôture.
class PageCagnotte extends StatelessWidget {
  const PageCagnotte({super.key, required this.app, required this.cagnotteId});

  final Cotifam app;
  final String cagnotteId;

  Future<void> _rouvrir(BuildContext context, Cagnotte c) async {
    final motif = await demanderTexte(
      context,
      titre: 'Rouvrir ? Le reste revient dans la cagnotte.',
      champ: 'Motif',
      action: 'Rouvrir',
    );
    if (motif == null || !context.mounted) return;
    await tenter(context, () => app.cagnottes.rouvrir(c, motif));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.registre,
    builder: (context, _) {
      final d = app.registre.donnees;
      final c = d.cagnotte(cagnotteId);
      final bilan = app.cagnottes.bilan(c);
      final caisse = app.registre.peut(Droit.tenirCaisse);
      final operations = d.principales(c.id, corrigees: true);
      final pour = c.membreId == null
          ? c.personne
          : d.famille.membre(c.membreId!).nom;
      return PageSimple(
        titre: c.titre,
        enfants: [
          Progression(bilan: bilan),
          if (!c.ouverte)
            Encadre(
              'Close le ${afficherJour(jourDe(c.closeLe!.toLocal()))}. '
              '${bilan.remis > 0
                  ? '${afficherMontant(bilan.remis)} remis à la personne concernée.'
                  : bilan.verse > 0
                  ? '${afficherMontant(bilan.verse)} versés dans la caisse commune.'
                  : bilan.verse < 0
                  ? 'La caisse commune a couvert ${afficherMontant(-bilan.verse)}.'
                  : 'Il ne restait rien.'}',
            ),
          if (c.ouverte && caisse) ...[
            FilledButton.icon(
              onPressed: () => ouvrir<void>(
                context,
                PagePaiement(app: app, cagnotteId: c.id),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Enregistrer une participation'),
            ),
            OutlinedButton(
              onPressed: () => ouvrir<void>(
                context,
                PageDepense(app: app, cagnotteId: c.id),
              ),
              child: const Text('Dépense'),
            ),
          ],
          Column(
            children: [
              LigneDetail('Événement', d.evenement(c.evenementId).nom),
              if (pour != null) LigneDetail('Pour', pour),
              if (c.limite != null)
                LigneDetail('Date limite', afficherJour(c.limite!)),
              LigneDetail('Reçu', afficherMontant(bilan.recu)),
              LigneDetail('Dépensé', afficherMontant(bilan.depense)),
              if (c.ouverte)
                LigneDetail('Disponible', afficherMontant(bilan.solde)),
            ],
          ),
          const TitreSection('Participants'),
          Column(
            children: [
              for (final p in bilan.participants)
                LigneDetail(
                  p.membre.nom,
                  p.attendu == null
                      ? p.paye == 0
                            ? 'Pas encore'
                            : afficherMontant(p.paye)
                      : '${afficherMontant(p.paye)} sur '
                            '${afficherMontant(p.attendu!)}',
                  couleur: p.aRelancer ? null : Couleurs.vert,
                ),
              for (final o in bilan.externes)
                LigneDetail(
                  '${o.tiers}, hors famille',
                  afficherMontant(o.montant),
                ),
            ],
          ),
          if (c.ouverte &&
              bilan.aRelancer.isNotEmpty &&
              app.registre.peut(Droit.partager))
            OutlinedButton.icon(
              onPressed: () => ouvrir<void>(
                context,
                PageRappels(app: app, cagnotteId: c.id),
              ),
              icon: const Icon(Icons.chat_outlined),
              label: Text(
                'Rappeler ceux qui restent (${bilan.aRelancer.length})',
              ),
            ),
          if (operations.isNotEmpty) const TitreSection('Opérations'),
          for (final o in operations) LigneOperation(app: app, operation: o),
          const SizedBox.shrink(),
          if (app.registre.peut(Droit.partager))
            OutlinedButton.icon(
              onPressed: () => ouvrir<void>(
                context,
                PagePartageCagnotte(app: app, cagnotte: c),
              ),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Partager le bilan'),
            ),
          if (caisse && c.ouverte)
            OutlinedButton(
              onPressed: () => ouvrir<void>(
                context,
                PageCagnotteModifier(app: app, cagnotte: c),
              ),
              child: const Text('Modifier'),
            ),
          if (caisse && c.ouverte)
            OutlinedButton(
              onPressed: () =>
                  ouvrir<void>(context, _PageCloture(app: app, cagnotte: c)),
              child: const Text('Clore la cagnotte'),
            ),
          if (caisse && !c.ouverte)
            OutlinedButton(
              onPressed: () => _rouvrir(context, c),
              child: const Text('Rouvrir la cagnotte'),
            ),
        ],
      );
    },
  );
}

/// Choix de ce que devient le reste.
class _PageCloture extends StatefulWidget {
  const _PageCloture({required this.app, required this.cagnotte});

  final Cotifam app;
  final Cagnotte cagnotte;

  @override
  State<_PageCloture> createState() => _PageClotureState();
}

class _PageClotureState extends State<_PageCloture> {
  late final int _solde = widget.app.registre.donnees.solde(widget.cagnotte.id);
  late final _nom = TextEditingController(
    text: widget.cagnotte.membreId == null
        ? widget.cagnotte.personne
        : widget.app.registre.famille.membre(widget.cagnotte.membreId!).nom,
  );
  bool? _remettre;

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: 'Clôture',
    bouton: 'Clore la cagnotte',
    enregistrer: () => widget.app.cagnottes.cloturer(
      widget.cagnotte,
      beneficiaire: (_remettre ?? false) ? _nom.text : null,
    ),
    champs: [
      Text(
        _solde > 0
            ? 'Il reste ${afficherMontant(_solde)}.'
            : _solde < 0
            ? 'Il manque ${afficherMontant(-_solde)}. La caisse commune '
                  'couvrira ce manque.'
            : 'Il ne reste rien.',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      if (_solde > 0)
        ChampChoix<bool>(
          titre: 'Que devient le reste ?',
          valeur: _remettre,
          obligatoire: true,
          choix: const {
            true: 'Remis à la personne concernée',
            false: 'Versé dans la caisse commune',
          },
          changer: (v) => setState(() => _remettre = v),
        ),
      if (_remettre ?? false)
        ChampTexte(
          key: const ValueKey('beneficiaire'),
          titre: 'Remis à',
          controleur: _nom,
          majuscules: TextCapitalization.words,
        ),
      const Text(
        'Après la clôture, plus aucune opération ne s’ajoute. Tu pourras '
        'rouvrir la cagnotte, avec un motif.',
      ),
    ],
  );
}
