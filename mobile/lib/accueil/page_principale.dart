import 'package:material_ui/material_ui.dart';

import '../cagnottes/page_cagnotte_modifier.dart';
import '../cagnottes/page_cagnottes.dart';
import '../cagnottes/page_evenements.dart';
import '../caisse/page_solde_depart.dart';
import '../codes/page_codes.dart';
import '../cotifam.dart';
import '../cotisations/gestion_cotisations.dart';
import '../ecrans/formulaire.dart';
import '../famille/page_cotisation.dart';
import '../famille/page_famille.dart';
import '../famille/page_historique.dart';
import '../famille/page_membre.dart';
import '../rappels/gestion_avis.dart';
import '../registre.dart';
import '../sauvegarde/page_sauvegarde.dart';
import '../theme.dart';
import 'page_confidentialite.dart';
import 'tableau_de_bord.dart';

/// Application ouverte sur une famille : les onglets du bas.
class PagePrincipale extends StatefulWidget {
  const PagePrincipale({super.key, required this.app});

  final Cotifam app;

  @override
  State<PagePrincipale> createState() => _PagePrincipaleState();
}

class _PagePrincipaleState extends State<PagePrincipale> {
  int _onglet = 0;
  bool _aRelancer = false;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Couleurs.bordeaux,
        foregroundColor: Colors.white,
        title: Text('Famille ${app.registre.famille.nom}'),
        actions: [
          if (app.codes.personnes.isNotEmpty)
            IconButton(
              tooltip: 'Verrouiller',
              onPressed: app.registre.verrouiller,
              icon: const Icon(Icons.lock_outline),
            ),
        ],
      ),
      floatingActionButton: switch (_onglet) {
        1 when app.registre.peut(Droit.administrer) =>
          FloatingActionButton.extended(
            key: const ValueKey('ajouter-membre'),
            onPressed: () => ouvrir<void>(context, PageMembre(app: app)),
            icon: const Icon(Icons.person_add),
            label: const Text('Ajouter un membre'),
          ),
        2 when app.registre.peut(Droit.tenirCaisse) =>
          FloatingActionButton.extended(
            key: const ValueKey('nouvelle-cagnotte'),
            onPressed: () =>
                ouvrir<void>(context, PageCagnotteModifier(app: app)),
            icon: const Icon(Icons.add),
            label: const Text('Nouvelle cagnotte'),
          ),
        _ => null,
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) => setState(() {
          _onglet = i;
          _aRelancer = false;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            selectedIcon: Icon(Icons.group),
            label: 'Membres',
          ),
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon: Icon(Icons.volunteer_activism),
            label: 'Cagnottes',
          ),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Plus'),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BandeTissee(),
          Expanded(
            child: switch (_onglet) {
              0 => TableauDeBord(
                app: app,
                voirRestants: () => setState(() {
                  _onglet = 1;
                  _aRelancer = true;
                }),
              ),
              1 => PageFamille(
                app: app,
                aRelancer: _aRelancer,
                filtrer: (v) => setState(() => _aRelancer = v),
              ),
              2 => PageCagnottes(app: app),
              _ => _Plus(app: app),
            },
          ),
        ],
      ),
    );
  }
}

class _Plus extends StatelessWidget {
  const _Plus({required this.app});

  final Cotifam app;

  Future<void> _changerAvis(BuildContext context, bool actifs) =>
      tenter(context, () async {
        if (!await app.avis.changer(actifs: actifs)) {
          throw const Regle(
            'Le téléphone refuse les notifications de Cotifam. Autorise-les '
            'dans ses réglages.',
          );
        }
      });

  @override
  Widget build(BuildContext context) {
    final f = app.registre.famille;
    final peut = app.registre.peut;
    return ListView(
      children: [
        if (peut(Droit.partager))
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Notifications d’échéance'),
            subtitle: const Text(
              'Sur ce téléphone, ${GestionAvis.joursAvant} jours avant la date '
              'limite et le lendemain',
            ),
            value: app.avis.actifs,
            onChanged: (v) => _changerAvis(context, v),
          ),
        for (final (icone, titre, aide, page) in [
          if (peut(Droit.administrer))
            (
              Icons.payments_outlined,
              'Cotisation',
              '${decrireMontants(f)}. ${decrireCalendrier(f)}.',
              PageCotisation(app: app),
            ),
          if (peut(Droit.tenirCaisse))
            (
              Icons.account_balance_wallet_outlined,
              'Solde de départ',
              'L’argent déjà présent avant Cotifam',
              PageSoldeDepart(app: app),
            ),
          if (peut(Droit.tenirCaisse))
            (
              Icons.event_outlined,
              'Événements',
              'La liste proposée pour les cagnottes',
              PageEvenements(app: app),
            ),
          if (peut(Droit.administrer))
            (
              Icons.lock_outline,
              'Codes d’accès',
              app.codes.personnes.isEmpty
                  ? 'Pour partager ce téléphone à plusieurs'
                  : 'Ouvert par ${app.registre.acteur.nom}',
              PageCodes(app: app),
            )
          else
            (
              Icons.lock_outline,
              'Mon code',
              'Ouvert par ${app.registre.acteur.nom}',
              PageCode(app: app, membre: app.registre.acteur),
            ),
          (
            Icons.history,
            'Historique',
            'Qui a fait quoi, et quand',
            PageHistorique(registre: app.registre),
          ),
          if (peut(Droit.partager))
            (
              Icons.save_outlined,
              'Sauvegarde',
              'Mettre les données à l’abri, ou les retrouver',
              PageSauvegarde(sauvegarde: app.sauvegarde),
            ),
          (
            Icons.privacy_tip_outlined,
            'Confidentialité',
            'Ce que Cotifam garde, et où',
            PageConfidentialite(exterieur: app.exterieur),
          ),
        ])
          ListTile(
            leading: Icon(icone),
            title: Text(titre),
            subtitle: Text(aide),
            onTap: () => ouvrir<void>(context, page),
          ),
      ],
    );
  }
}
