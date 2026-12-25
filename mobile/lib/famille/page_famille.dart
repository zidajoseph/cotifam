import 'package:material_ui/material_ui.dart';

import '../accueil/page_accueil.dart';
import '../sauvegarde/gestion_sauvegarde.dart';
import '../sauvegarde/page_sauvegarde.dart';
import '../theme.dart';
import 'gestion_famille.dart';
import 'modeles.dart';
import 'page_cotisation.dart';
import 'page_historique.dart';
import 'page_membre.dart';
import 'telephone.dart';

class PageFamille extends StatelessWidget {
  const PageFamille({
    super.key,
    required this.gestion,
    required this.sauvegarde,
  });

  final GestionFamille gestion;
  final GestionSauvegarde sauvegarde;

  void _ouvrir(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final famille = gestion.famille!;
    final membres = famille.actifs;
    final avecNumero = membres.where((m) => m.numeros.isNotEmpty).length;
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Couleurs.bordeaux,
        foregroundColor: Colors.white,
        title: Text('Famille ${famille.nom}'),
        actions: [
          PopupMenuButton<Widget>(
            onSelected: (page) => _ouvrir(context, page),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: PageHistorique(gestion: gestion),
                child: const Text('Historique'),
              ),
              PopupMenuItem(
                value: PageCotisation(gestion: gestion),
                child: const Text('Cotisation'),
              ),
              PopupMenuItem(
                value: PageSauvegarde(sauvegarde: sauvegarde),
                child: const Text('Sauvegarde'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ouvrir(context, PageMembre(gestion: gestion)),
        icon: const Icon(Icons.person_add),
        label: const Text('Ajouter un membre'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BandeTissee(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                ListenableBuilder(
                  listenable: sauvegarde,
                  builder: (context, _) => sauvegarde.aRappeler
                      ? _RappelSauvegarde(
                          derniere: sauvegarde.derniere,
                          ouvrir: () => _ouvrir(
                            context,
                            PageSauvegarde(sauvegarde: sauvegarde),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        membres.length == 1
                            ? '1 membre'
                            : '${membres.length} membres',
                        style: textes.headlineSmall,
                      ),
                      Text(
                        avecNumero == membres.length
                            ? 'Tous les numéros sont enregistrés'
                            : '$avecNumero sur ${membres.length} avec un '
                                  'numéro enregistré',
                      ),
                    ],
                  ),
                ),
                for (final m in membres)
                  _LigneMembre(
                    membre: m,
                    parPaliers: famille.parPaliers,
                    montant: famille.paliers[m.palier] ?? 0,
                    ouvrir: () => _ouvrir(
                      context,
                      PageMembre(gestion: gestion, membre: m),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RappelSauvegarde extends StatelessWidget {
  const _RappelSauvegarde({required this.derniere, required this.ouvrir});

  final DateTime? derniere;
  final VoidCallback ouvrir;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Couleurs.rosePale,
      child: ListTile(
        onTap: ouvrir,
        textColor: Couleurs.encre,
        iconColor: Couleurs.bordeaux,
        leading: const Icon(Icons.save_outlined),
        title: Text(
          derniere == null
              ? 'Aucune sauvegarde pour le moment'
              : 'Dernière sauvegarde le ${afficherDate(derniere!)}',
        ),
        subtitle: const Text(
          'Si le téléphone est perdu, les données le sont aussi. '
          'Sauvegarder maintenant.',
        ),
      ),
    );
  }
}

class _LigneMembre extends StatelessWidget {
  const _LigneMembre({
    required this.membre,
    required this.parPaliers,
    required this.montant,
    required this.ouvrir,
  });

  final Membre membre;
  final bool parPaliers;
  final int montant;
  final VoidCallback ouvrir;

  @override
  Widget build(BuildContext context) {
    final roles = [
      if (membre.admin) 'Administre la famille',
      if (membre.tresorier)
        membre.admin ? 'garde la caisse' : 'Garde la caisse',
    ].join(' et ');
    final numeros = membre.numeros.map((n) => n.valeur).toList();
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
          if (numeros.isEmpty)
            const Text(
              'Numéro à ajouter',
              style: TextStyle(color: Couleurs.alerte),
            )
          else
            Text(
              numeros.length == 1
                  ? afficherNumero(numeros.first)
                  : '${afficherNumero(numeros.first)} et '
                        '${numeros.length - 1} autre'
                        '${numeros.length > 2 ? 's' : ''}',
            ),
          if (roles.isNotEmpty) Text(roles),
        ],
      ),
      trailing: Text(afficherMontant(montant)),
    );
  }
}
