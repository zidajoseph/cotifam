import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../registre.dart';
import '../theme.dart';
import 'champ_code.dart';
import 'page_codes.dart';

/// Demande qui ouvre l'application, et son code.
class PageVerrou extends StatefulWidget {
  const PageVerrou({super.key, required this.app});

  final Cotifam app;

  @override
  State<PageVerrou> createState() => _PageVerrouState();
}

class _PageVerrouState extends State<PageVerrou> {
  final _code = TextEditingController();
  late String? _personne = widget.app.codes.personnes.length == 1
      ? widget.app.codes.personnes.single.id
      : null;
  String? _erreur;
  bool _enCours = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _ouvrir() async {
    final personne = _personne;
    if (_enCours) return;
    if (personne == null) {
      return setState(() => _erreur = 'Choisis d’abord ton nom.');
    }
    setState(() {
      _enCours = true;
      _erreur = null;
    });
    String erreur;
    try {
      // Réussi, l'écran de verrouillage disparaît de lui-même.
      return await widget.app.codes.ouvrir(personne, _code.text);
    } on Regle catch (e) {
      erreur = e.message;
    } catch (_) {
      erreur = 'Cotifam n’a pas pu s’ouvrir. Réessaie.';
    }
    if (!mounted) return;
    _code.clear();
    setState(() {
      _erreur = erreur;
      _enCours = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Couleurs.bordeaux,
      foregroundColor: Colors.white,
      title: Text('Famille ${widget.app.registre.famille.nom}'),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            const TitreSection('Qui ouvre Cotifam ?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in widget.app.codes.personnes)
                  ChoiceChip(
                    label: Text(m.nom),
                    selected: _personne == m.id,
                    onSelected: (_) => setState(() {
                      _personne = m.id;
                      _erreur = null;
                    }),
                  ),
              ],
            ),
            ChampCode(
              key: const ValueKey('code'),
              titre: 'Code',
              controleur: _code,
              erreur: _erreur,
              valider: _ouvrir,
            ),
            FilledButton(
              onPressed: _enCours ? null : _ouvrir,
              child: Text(_enCours ? 'Vérification…' : 'Ouvrir'),
            ),
            TextButton(
              onPressed: () =>
                  ouvrir<void>(context, _PageOubli(app: widget.app)),
              child: const Text('Code oublié ?'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PageOubli extends StatefulWidget {
  const _PageOubli({required this.app});

  final Cotifam app;

  @override
  State<_PageOubli> createState() => _PageOubliState();
}

class _PageOubliState extends State<_PageOubli> {
  final _secours = TextEditingController();
  final _code = TextEditingController();
  final _encore = TextEditingController();
  late final _administrateurs = widget.app.codes.administrateurs;
  late String? _personne = _administrateurs.firstOrNull?.id;

  @override
  void dispose() {
    for (final c in [_secours, _code, _encore]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: 'Code oublié',
    bouton: 'Changer mon code',
    enregistrer: () => widget.app.depanner(
      membreId: _personne!,
      secours: _secours.text,
      code: _code.text,
    ),
    // L'application s'ouvre et montre le prochain code de secours.
    ensuite: () {},
    champs: [
      const Text(
        'Une personne qui administre la famille peut te donner un nouveau '
        'code, dans Plus puis Codes d’accès.',
      ),
      const TitreSection('Avec le code de secours'),
      const Text('Pour une personne qui administre la famille.'),
      if (_administrateurs.length > 1)
        ChampChoix<String>(
          titre: 'Ton nom',
          valeur: _personne,
          choix: {for (final m in _administrateurs) m.id: m.nom},
          changer: (v) => setState(() => _personne = v),
        ),
      ChampTexte(
        key: const ValueKey('secours'),
        titre: 'Code de secours',
        controleur: _secours,
        majuscules: TextCapitalization.characters,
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

/// Cache l'application derrière l'écran de code quand elle est verrouillée.
/// Les pages ouvertes restent en place, avec leur saisie.
class Verrou extends StatelessWidget {
  const Verrou({
    super.key,
    required this.app,
    required this.navigateur,
    required this.child,
  });

  final Cotifam app;
  final GlobalKey<NavigatorState> navigateur;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app.registre, app.secoursAMontrer]),
    child: child,
    builder: (context, child) {
      final verrouille = app.registre.verrouille;
      final secours = app.secoursAMontrer.value;
      final cache = verrouille || secours != null;
      return Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: cache,
            child: TickerMode(
              enabled: !cache,
              child: ExcludeFocus(excluding: cache, child: child!),
            ),
          ),
          if (cache)
            HeroControllerScope.none(
              key: ValueKey(verrouille),
              child: Navigator(
                key: verrouille ? navigateur : null,
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => verrouille
                      ? PageVerrou(app: app)
                      : PageCodeSecours(
                          code: secours!,
                          ensuite: () => app.secoursAMontrer.value = null,
                        ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
