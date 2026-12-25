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
  final _cotisation = SaisieCotisation(
    unique: 5000,
    paliers: {'A': 10000, 'B': 5000, 'C': 2000},
  );
  bool _caisse = false;
  bool _enCours = false;

  @override
  void dispose() {
    _nom.dispose();
    _monNom.dispose();
    _cotisation.liberer();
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
        paliers: _cotisation.lire(),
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
                const SizedBox(height: 16),
                ChampsCotisation(saisie: _cotisation),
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
