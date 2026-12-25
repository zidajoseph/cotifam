import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../theme.dart';
import 'bilan_cagnotte.dart';
import 'modeles.dart';
import 'page_cagnotte.dart';

/// Cagnottes ouvertes, puis closes.
class PageCagnottes extends StatelessWidget {
  const PageCagnottes({super.key, required this.app});

  final Cotifam app;

  @override
  Widget build(BuildContext context) {
    final toutes = app.registre.donnees.cagnottes.reversed;
    final ouvertes = toutes.where((c) => c.ouverte).toList();
    final closes = toutes.where((c) => !c.ouverte).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
      children: [
        const TitreSection('Cagnottes'),
        const SizedBox(height: 8),
        if (ouvertes.isEmpty)
          const Text(
            'Une cagnotte rassemble l’argent d’un événement, comme un mariage '
            'ou un décès, à part de la caisse commune.',
          ),
        for (final c in ouvertes) _Carte(app: app, cagnotte: c),
        if (closes.isNotEmpty) ...[
          const SizedBox(height: 24),
          const TitreSection('Closes'),
          const SizedBox(height: 8),
          for (final c in closes) _Carte(app: app, cagnotte: c),
        ],
      ],
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({required this.app, required this.cagnotte});

  final Cotifam app;
  final Cagnotte cagnotte;

  @override
  Widget build(BuildContext context) {
    final d = app.registre.donnees;
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ouvrir<void>(
          context,
          PageCagnotte(app: app, cagnotteId: cagnotte.id),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text(
                cagnotte.titre,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(d.evenement(cagnotte.evenementId).nom),
              Progression(bilan: app.cagnottes.bilan(cagnotte)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Somme reçue, face à l'objectif s'il y en a un.
class Progression extends StatelessWidget {
  const Progression({super.key, required this.bilan});

  final BilanCagnotte bilan;

  @override
  Widget build(BuildContext context) {
    final cible = bilan.cible;
    final donateurs = bilan.donateurs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          cible == null
              ? '${afficherMontant(bilan.recu)} reçus'
              : '${afficherMontant(bilan.recu)} sur ${afficherMontant(cible)}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        if (cible != null)
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (bilan.recu / cible).clamp(0, 1).toDouble(),
              minHeight: 10,
              borderRadius: BorderRadius.circular(5),
              color: Couleurs.vert,
              backgroundColor: Couleurs.rosePale,
            ),
          ),
        Text(switch (donateurs) {
          0 => 'Personne n’a encore participé',
          1 => '1 personne a participé',
          _ => '$donateurs personnes ont participé',
        }),
      ],
    );
  }
}
