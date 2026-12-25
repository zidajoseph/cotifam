import 'package:material_ui/material_ui.dart';

import 'champs.dart';
import 'gestion_famille.dart';

class PageCreation extends StatefulWidget {
  const PageCreation({super.key, required this.gestion});

  final GestionFamille gestion;

  @override
  State<PageCreation> createState() => _PageCreationState();
}

class _PageCreationState extends State<PageCreation> {
  final _formulaire = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _monNom = TextEditingController();
  final _paliers = {
    'A': TextEditingController(text: '10000'),
    'B': TextEditingController(text: '5000'),
    'C': TextEditingController(text: '2000'),
  };
  bool _caisse = false;
  bool _enCours = false;

  @override
  void dispose() {
    for (final c in [_nom, _monNom, ..._paliers.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _creer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    final reussi = await tenter(
      context,
      () => widget.gestion.creer(
        nom: _nom.text,
        monNom: _monNom.text,
        jeGardeLaCaisse: _caisse,
        paliers: lirePaliers(_paliers),
      ),
    );
    if (!mounted) return;
    if (reussi) {
      Navigator.of(context).pop();
    } else {
      setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Créer ma famille')),
      body: SafeArea(
        child: Form(
          key: _formulaire,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('nom-famille'),
                  controller: _nom,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la famille',
                  ),
                  validator: champObligatoire,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('mon-nom'),
                  controller: _monNom,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Ton prénom et ton nom',
                  ),
                  validator: champObligatoire,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Je garde la caisse'),
                  subtitle: const Text(
                    'Tu pourras confier la caisse à quelqu’un d’autre.',
                  ),
                  value: _caisse,
                  onChanged: (v) => setState(() => _caisse = v),
                ),
                const SizedBox(height: 16),
                Text('Cotisation mensuelle', style: textes.titleLarge),
                const SizedBox(height: 4),
                const Text(
                  'Trois paliers, à attribuer à chacun selon ses moyens.',
                ),
                const SizedBox(height: 16),
                ChampsPaliers(controleurs: _paliers),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _enCours ? null : _creer,
                  child: const Text('Créer la famille'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
