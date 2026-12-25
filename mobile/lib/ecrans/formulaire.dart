import 'package:material_ui/material_ui.dart';

import '../registre.dart';
import '../theme.dart';

/// Affiche un message en bas de l'écran, à la place du précédent.
void annoncer(ScaffoldMessengerState messages, String texte) => messages
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(texte)));

/// Lance une action et affiche le message si une règle la refuse.
/// Rend `true` si tout s'est bien passé.
Future<bool> tenter(
  BuildContext context,
  Future<void> Function() action, {
  String echec = 'L’enregistrement a échoué. Rien n’a été modifié.',
}) async {
  final messages = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } on Regle catch (e) {
    annoncer(messages, e.message);
  } catch (_) {
    annoncer(messages, echec);
  }
  return false;
}

Future<T?> ouvrir<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

/// Demande un accord avant une action.
Future<bool> confirmer(
  BuildContext context, {
  required String titre,
  required String texte,
  required String action,
}) async {
  final accord = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titre),
      content: Text(texte),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return accord ?? false;
}

/// Demande un texte obligatoire, comme le motif d'une annulation.
Future<String?> demanderTexte(
  BuildContext context, {
  required String titre,
  required String champ,
  required String action,
}) => showDialog<String>(
  context: context,
  builder: (_) => _DialogueTexte(titre: titre, champ: champ, action: action),
);

class _DialogueTexte extends StatefulWidget {
  const _DialogueTexte({
    required this.titre,
    required this.champ,
    required this.action,
  });

  final String titre;
  final String champ;
  final String action;

  @override
  State<_DialogueTexte> createState() => _DialogueTexteState();
}

class _DialogueTexteState extends State<_DialogueTexte> {
  final _texte = TextEditingController();
  bool _vide = false;

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  void _valider() {
    final texte = _texte.text.trim();
    if (texte.isEmpty) return setState(() => _vide = true);
    Navigator.of(context).pop(texte);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titre),
    content: TextField(
      controller: _texte,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: widget.champ,
        errorText: _vide ? 'À remplir' : null,
      ),
      onSubmitted: (_) => _valider(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Fermer'),
      ),
      TextButton(onPressed: _valider, child: Text(widget.action)),
    ],
  );
}

/// Page qui défile, avec les marges communes à toute l'application.
class PageSimple extends StatelessWidget {
  const PageSimple({super.key, required this.titre, required this.enfants});

  final String titre;
  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(titre)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: enfants,
        ),
      ),
    ),
  );
}

/// Page avec des champs et un bouton. Elle se ferme quand l'enregistrement a
/// réussi, et bloque le bouton entre-temps.
class PageFormulaire extends StatefulWidget {
  const PageFormulaire({
    super.key,
    required this.titre,
    required this.bouton,
    required this.enregistrer,
    required this.champs,
    this.valider,
    this.confirmer,
    this.ensuite,
    this.autres = const [],
  });

  final String titre;
  final String bouton;
  final Future<void> Function() enregistrer;
  final List<Widget> champs;

  /// Contrôle ajouté à celui des champs.
  final bool Function()? valider;

  /// Question posée quand tout est rempli. `false` revient au formulaire.
  final Future<bool> Function()? confirmer;

  /// Remplace la fermeture de la page.
  final VoidCallback? ensuite;

  /// Boutons sous le bouton principal.
  final List<Widget> autres;

  @override
  State<PageFormulaire> createState() => _PageFormulaireState();
}

class _PageFormulaireState extends State<PageFormulaire> {
  final _formulaire = GlobalKey<FormState>();
  bool _enCours = false;

  Future<void> _enregistrer() async {
    final champsValides = _formulaire.currentState!.validate();
    final complet = (widget.valider?.call() ?? true) && champsValides;
    setState(() => _enCours = true);
    final reussi =
        complet &&
        (await widget.confirmer?.call() ?? true) &&
        mounted &&
        await tenter(context, widget.enregistrer);
    if (!mounted) return;
    if (!reussi) return setState(() => _enCours = false);
    if (widget.ensuite case final ensuite?) return ensuite();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formulaire,
    child: PageSimple(
      titre: widget.titre,
      enfants: [
        ...widget.champs,
        const SizedBox.shrink(),
        FilledButton(
          onPressed: _enCours ? null : _enregistrer,
          child: Text(widget.bouton),
        ),
        ...widget.autres,
      ],
    ),
  );
}

class TitreSection extends StatelessWidget {
  const TitreSection(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(texte, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// Interrupteur aligné sur les marges de la page.
class Interrupteur extends StatelessWidget {
  const Interrupteur({
    super.key,
    required this.titre,
    required this.valeur,
    required this.changer,
    this.aide,
  });

  final String titre;
  final String? aide;
  final bool valeur;
  final ValueChanged<bool> changer;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(titre),
    subtitle: aide == null ? null : Text(aide!),
    value: valeur,
    onChanged: changer,
  );
}

/// Un titre et sa valeur, sur une ligne.
class LigneDetail extends StatelessWidget {
  const LigneDetail(this.titre, this.valeur, {super.key, this.couleur});

  final String titre;
  final String valeur;
  final Color? couleur;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Expanded(
          flex: 2,
          child: Text(titre, style: const TextStyle(color: Couleurs.texteDoux)),
        ),
        Expanded(
          flex: 3,
          child: Text(
            valeur,
            textAlign: TextAlign.end,
            style: TextStyle(fontWeight: FontWeight.w600, color: couleur),
          ),
        ),
      ],
    ),
  );
}
