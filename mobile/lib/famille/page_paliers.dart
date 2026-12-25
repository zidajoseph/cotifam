import 'package:material_ui/material_ui.dart';

import 'champs.dart';
import 'gestion_famille.dart';

class PagePaliers extends StatefulWidget {
  const PagePaliers({super.key, required this.gestion});

  final GestionFamille gestion;

  @override
  State<PagePaliers> createState() => _PagePaliersState();
}

class _PagePaliersState extends State<PagePaliers> {
  final _formulaire = GlobalKey<FormState>();
  late final _paliers = {
    for (final MapEntry(key: code, value: montant)
        in widget.gestion.famille!.paliers.entries)
      code: TextEditingController(text: '$montant'),
  };
  bool _enCours = false;

  @override
  void dispose() {
    for (final c in _paliers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    final reussi = await tenter(
      context,
      () => widget.gestion.changerPaliers(lirePaliers(_paliers)),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Paliers')),
      body: SafeArea(
        child: Form(
          key: _formulaire,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChampsPaliers(controleurs: _paliers),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _enCours ? null : _enregistrer,
                  child: const Text('Enregistrer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
