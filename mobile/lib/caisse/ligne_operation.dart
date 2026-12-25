import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../dates.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../theme.dart';
import 'gestion_caisse.dart';
import 'modeles.dart';
import 'page_operation.dart';

/// Ce que l'opération a fait, en quelques mots.
String titreOperation(Famille f, Operation o) => switch (o.type) {
  TypeOperation.cotisation || TypeOperation.contribution =>
    o.membreId == null ? o.tiers! : f.membre(o.membreId!).nom,
  TypeOperation.depense || TypeOperation.transfert => o.motif!,
  _ => o.type.titre,
};

/// Opération dans une liste. Un appui montre le détail.
class LigneOperation extends StatelessWidget {
  const LigneOperation({
    super.key,
    required this.app,
    required this.operation,
    this.titre,
    this.dansPage = true,
  });

  final Cotifam app;
  final Operation operation;
  final String? titre;

  /// La page a déjà ses marges.
  final bool dansPage;

  @override
  Widget build(BuildContext context) {
    final o = operation;
    final d = app.registre.donnees;
    final correction = d.corrections[o.id];
    final deplacement = o.type == TypeOperation.deplacement;
    final signe = deplacement
        ? ''
        : o.montant > 0
        ? '+'
        : '-';
    return ListTile(
      onTap: () =>
          ouvrir<void>(context, PageOperation(app: app, operationId: o.id)),
      contentPadding: dansPage ? EdgeInsets.zero : null,
      leading: Icon(
        deplacement
            ? Icons.swap_horiz
            : o.montant > 0
            ? Icons.south_west
            : Icons.north_east,
        color: o.montant > 0 && !deplacement
            ? Couleurs.vert
            : Couleurs.bordeaux,
      ),
      title: Text(titre ?? titreOperation(d.famille, o)),
      subtitle: Text(
        [
          if (correction != null)
            correction.remplaceePar == null ? 'Annulé' : 'Corrigé',
          afficherJour(o.date),
          if (deplacement) o.motif! else nommerPoche(d.famille, o.numero),
        ].join(', '),
      ),
      trailing: Text(
        '$signe${afficherMontant(o.montant.abs())}',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          decoration: correction == null ? null : TextDecoration.lineThrough,
        ),
      ),
    );
  }
}

/// Toutes les opérations, corrigées comprises.
class PageOperations extends StatelessWidget {
  const PageOperations({super.key, required this.app, this.cagnotteId});

  final Cotifam app;
  final String? cagnotteId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Opérations')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: app.registre,
        builder: (context, _) {
          final lignes = app.registre.donnees.principales(
            cagnotteId,
            corrigees: true,
          );
          return ListView.separated(
            itemCount: lignes.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) =>
                LigneOperation(app: app, operation: lignes[i], dansPage: false),
          );
        },
      ),
    ),
  );
}
