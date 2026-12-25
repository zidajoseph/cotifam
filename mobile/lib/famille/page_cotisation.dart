import 'package:material_ui/material_ui.dart';

import 'champs.dart';
import 'gestion_famille.dart';

class PageCotisation extends StatefulWidget {
  const PageCotisation({super.key, required this.gestion});

  final GestionFamille gestion;

  @override
  State<PageCotisation> createState() => _PageCotisationState();
}

class _PageCotisationState extends State<PageCotisation> {
  final _formulaire = GlobalKey<FormState>();
  late final _cotisation = SaisieCotisation.depuis(widget.gestion.famille!);
  bool _enCours = false;

  @override
  void dispose() {
    _cotisation.liberer();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    final reussi = await tenter(
      context,
      () => widget.gestion.changerPaliers(_cotisation.lire()),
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
      appBar: AppBar(title: const Text('Cotisation mensuelle')),
      body: SafeArea(
        child: Form(
          key: _formulaire,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChampsCotisation(saisie: _cotisation),
                const SizedBox(height: 12),
                if (!widget.gestion.famille!.parPaliers)
                  const Text(
                    'Avec les paliers, tout le monde commence au palier A. '
                    'Change ensuite chacun sur sa fiche.',
                  ),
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
