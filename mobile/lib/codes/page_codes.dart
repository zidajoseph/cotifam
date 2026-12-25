import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../dates.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../registre.dart';
import '../theme.dart';
import 'champ_code.dart';
import 'gestion_codes.dart';
import 'modeles.dart';

/// Liste des membres, avec ou sans code. Réservée aux administrateurs.
class PageCodes extends StatelessWidget {
  const PageCodes({super.key, required this.app});

  final Cotifam app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.registre,
    builder: (context, _) {
      final codes = app.codes;
      return PageSimple(
        titre: 'Codes d’accès',
        enfants: [
          Text(
            codes.personnes.isEmpty
                ? 'Aucun code : toute personne qui ouvre Cotifam sur ce '
                      'téléphone peut tout faire. Commence par ton propre code '
                      'si tu administres la famille.'
                : 'Chacun ouvre Cotifam avec son code, et l’historique note '
                      'qui a agi. Les droits viennent du rôle de chaque membre.',
          ),
          for (final m in app.registre.famille.actifs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => ouvrir<void>(context, PageCode(app: app, membre: m)),
              leading: Icon(
                codes.aUnCode(m) ? Icons.lock_outline : Icons.lock_open,
                color: codes.aUnCode(m) ? Couleurs.vert : null,
              ),
              title: Text(m.nom),
              subtitle: Text(
                '${decrireRole(m)}. '
                '${codes.aUnCode(m) ? 'A un code' : 'Sans code'}',
              ),
            ),
          if (codes.personnes.isNotEmpty)
            OutlinedButton(
              onPressed: () async {
                String? secours;
                final reussi = await tenter(
                  context,
                  () async => secours = await codes.changerSecours(),
                );
                if (reussi && context.mounted) {
                  await ouvrir<void>(context, PageCodeSecours(code: secours!));
                }
              },
              child: const Text('Nouveau code de secours'),
            ),
          const Text(
            'Ces codes évitent les erreurs et les regards indiscrets sur un '
            'téléphone partagé. Ils ne remplacent pas le verrouillage du '
            'téléphone.',
            style: TextStyle(color: Couleurs.texteDoux),
          ),
        ],
      );
    },
  );
}

/// Donner, changer ou retirer le code d'un membre.
class PageCode extends StatefulWidget {
  const PageCode({super.key, required this.app, required this.membre});

  final Cotifam app;
  final Membre membre;

  @override
  State<PageCode> createState() => _PageCodeState();
}

class _PageCodeState extends State<PageCode> {
  final _ancien = TextEditingController();
  final _code = TextEditingController();
  final _encore = TextEditingController();
  late final bool _existe = widget.app.codes.aUnCode(widget.membre);
  late final bool _leSien =
      _existe && widget.membre.id == widget.app.registre.acteur.id;
  String? _secours;

  @override
  void dispose() {
    for (final c in [_ancien, _code, _encore]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _retirer() async {
    final codes = widget.app.codes;
    final m = widget.membre;
    final accord = await confirmer(
      context,
      titre: 'Retirer le code ${avecDe(m.prenom)} ?',
      texte: codes.personnes.length == 1
          ? 'C’est le dernier code : Cotifam s’ouvrira sans code, et toute '
                'personne pourra tout faire.'
          : '${m.prenom} ne pourra plus ouvrir Cotifam sur ce téléphone.',
      action: 'Retirer',
    );
    if (!accord || !mounted) return;
    if (await tenter(context, () => codes.retirer(m)) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: _leSien ? 'Mon code' : 'Code ${avecDe(widget.membre.prenom)}',
    bouton: _existe ? 'Changer le code' : 'Créer le code',
    enregistrer: () async => _secours = await widget.app.codes.definir(
      widget.membre,
      _code.text,
      ancien: _ancien.text,
    ),
    ensuite: () {
      final page = Navigator.of(context);
      if (_secours case final secours?) {
        page.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => PageCodeSecours(code: secours),
          ),
        );
      } else {
        page.pop();
      }
    },
    autres: [
      if (_existe && widget.app.registre.peut(Droit.administrer))
        OutlinedButton(
          onPressed: _retirer,
          child: const Text('Retirer ce code'),
        ),
    ],
    champs: [
      Text('${widget.membre.nom}. ${decrireRole(widget.membre)}.'),
      if (_leSien)
        ChampCode(
          key: const ValueKey('ancien-code'),
          titre: 'Code actuel',
          controleur: _ancien,
        ),
      ChampCode(
        key: const ValueKey('nouveau-code'),
        titre: 'Nouveau code, 4 à 8 chiffres',
        controleur: _code,
      ),
      ChampCode(
        key: const ValueKey('encore-code'),
        titre: 'Encore une fois',
        controleur: _encore,
        egalA: _code,
      ),
    ],
  );
}

/// Montre le code de secours, une seule fois.
class PageCodeSecours extends StatelessWidget {
  const PageCodeSecours({super.key, required this.code, this.ensuite});

  final String code;

  /// Remplace la fermeture de la page.
  final VoidCallback? ensuite;

  @override
  Widget build(BuildContext context) => PageSimple(
    titre: 'Code de secours',
    enfants: [
      const Text(
        'Note ce code sur un papier et garde-le hors de ce téléphone. Il ne '
        's’affichera plus.',
      ),
      Text(
        GestionCodes.afficherSecours(code),
        key: const ValueKey('code-secours'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      ),
      const Text(
        'Il sert si tous les administrateurs oublient leur code. Sans lui, les '
        'données ne pourraient plus s’ouvrir.',
      ),
      FilledButton(
        onPressed: ensuite ?? () => Navigator.of(context).pop(),
        child: const Text('C’est noté'),
      ),
    ],
  );
}
