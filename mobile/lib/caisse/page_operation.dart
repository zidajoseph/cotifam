import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../cotisations/page_paiement.dart';
import '../dates.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../partage/recu.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import '../theme.dart';
import 'gestion_caisse.dart';
import 'modeles.dart';
import 'page_deplacement.dart';
import 'page_depense.dart';
import 'page_solde_depart.dart';

/// Détail d'une opération, avec sa correction éventuelle.
class PageOperation extends StatelessWidget {
  const PageOperation({
    super.key,
    required this.app,
    required this.operationId,
  });

  final Cotifam app;
  final String operationId;

  Future<void> _annuler(BuildContext context, Operation o) async {
    final motif = await demanderTexte(
      context,
      titre: 'Annuler cette opération ?',
      champ: 'Motif',
      action: 'Annuler l’opération',
    );
    if (motif == null || !context.mounted) return;
    await tenter(context, () => app.caisse.annuler(o, motif));
  }

  Widget? _pageCorrection(Operation o) => switch (o.type) {
    TypeOperation.cotisation ||
    TypeOperation.contribution => PagePaiement(app: app, remplace: o),
    TypeOperation.depense => PageDepense(app: app, remplace: o),
    TypeOperation.deplacement => PageDeplacement(app: app, remplace: o),
    TypeOperation.soldeDepart => PageSoldeDepart(app: app, remplace: o),
    _ => null,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.registre,
    builder: (context, _) {
      final d = app.registre.donnees;
      final o = d.operations.firstWhere((o) => o.id == operationId);
      final correction = d.corrections[o.id];
      final modifiable =
          correction == null &&
          app.registre.peut(Droit.tenirCaisse) &&
          (o.cagnotteId == null || d.cagnotte(o.cagnotteId!).ouverte);
      final recu =
          correction == null &&
          app.registre.peut(Droit.tenirCaisse) &&
          (o.type == TypeOperation.cotisation ||
              o.type == TypeOperation.contribution);
      final page = _pageCorrection(o);
      return PageSimple(
        titre: o.type.titre,
        enfants: [
          if (correction != null) _Correction(app: app, correction: correction),
          Text(
            afficherMontant(o.montant.abs()),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: Couleurs.bordeaux,
              fontWeight: FontWeight.w700,
              decoration: correction == null
                  ? null
                  : TextDecoration.lineThrough,
            ),
          ),
          _details(d, o),
          if (o.photoId case final id?) _Justificatif(app: app, id: id),
          if (recu)
            FilledButton.icon(
              onPressed: () =>
                  ouvrir<void>(context, PageRecu(app: app, paiement: o)),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Partager un reçu'),
            ),
          if (modifiable && page != null)
            OutlinedButton(
              onPressed: () => ouvrir<void>(context, page),
              child: const Text('Corriger'),
            ),
          if (modifiable && page != null)
            OutlinedButton(
              onPressed: () => _annuler(context, o),
              child: const Text('Annuler cette opération'),
            ),
        ],
      );
    },
  );

  Widget _details(Donnees d, Operation o) {
    final f = d.famille;
    final frais = d.operations
        .where(
          (x) =>
              o.lien != null &&
              x.lien == o.lien &&
              x.type == TypeOperation.frais,
        )
        .fold(0, (total, x) => total - x.montant);
    return Column(
      children: [
        for (final (titre, valeur) in [
          if (o.cagnotteId != null)
            ('Cagnotte', d.cagnotte(o.cagnotteId!).titre),
          if (o.membreId != null) ('Membre', f.membre(o.membreId!).nom),
          if (o.tiers != null)
            (o.montant > 0 ? 'De la part de' : 'Bénéficiaire', o.tiers!),
          if (o.motif != null) ('Motif', o.motif!),
          if (o.type == TypeOperation.cotisation && d.actives.contains(o))
            ('Pour', periodesPayees(d, o)),
          ('Date', afficherJour(o.date)),
          if (o.type != TypeOperation.deplacement)
            (
              o.montant > 0 ? 'Reçu sur' : 'Payé avec',
              nommerPoche(f, o.numero),
            ),
          if (frais > 0) ('Frais', afficherMontant(frais)),
          if (o.origine != null) ('Montant envoyé', o.origine!),
          if (o.reference != null) ('Référence', o.reference!),
          ('Enregistré par', '${o.auteur}, le ${afficherDate(o.creeLe)}'),
        ])
          LigneDetail(titre, valeur),
      ],
    );
  }
}

class _Correction extends StatelessWidget {
  const _Correction({required this.app, required this.correction});

  final Cotifam app;
  final Correction correction;

  @override
  Widget build(BuildContext context) {
    final nouvelle = correction.remplaceePar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Encadre(
          '${nouvelle == null ? 'Annulé' : 'Corrigé'} le '
          '${afficherDate(correction.quand)} par ${correction.auteur}. '
          'Motif : ${correction.motif}. Cette opération ne compte plus.',
        ),
        if (nouvelle != null)
          OutlinedButton(
            onPressed: () => ouvrir<void>(
              context,
              PageOperation(app: app, operationId: nouvelle),
            ),
            child: const Text('Voir l’opération corrigée'),
          ),
      ],
    );
  }
}

class _Justificatif extends StatefulWidget {
  const _Justificatif({required this.app, required this.id});

  final Cotifam app;
  final String id;

  @override
  State<_Justificatif> createState() => _JustificatifState();
}

class _JustificatifState extends State<_Justificatif> {
  late final _photo = widget.app.registre.stockage.lirePhoto(widget.id);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _photo,
    builder: (context, resultat) => switch (resultat) {
      AsyncSnapshot(data: final octets?) => Image.memory(
        octets,
        semanticLabel: 'Photo du justificatif',
        errorBuilder: (_, _, _) => const Text('Photo illisible.'),
      ),
      AsyncSnapshot(connectionState: ConnectionState.done) => const Text(
        'La photo n’a pas pu être lue.',
      ),
      _ => const LinearProgressIndicator(),
    },
  );
}
