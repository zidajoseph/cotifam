import 'package:material_ui/material_ui.dart';

import '../ecrans/formulaire.dart';
import '../dates.dart';
import 'gestion_sauvegarde.dart';
import 'page_restauration.dart';

class PageSauvegarde extends StatefulWidget {
  const PageSauvegarde({super.key, required this.sauvegarde});

  final GestionSauvegarde sauvegarde;

  @override
  State<PageSauvegarde> createState() => _PageSauvegardeState();
}

class _PageSauvegardeState extends State<PageSauvegarde> {
  final _formulaire = GlobalKey<FormState>();
  final _motDePasse = TextEditingController();
  final _confirmation = TextEditingController();
  bool _proteger = false;
  bool _enCours = false;

  @override
  void dispose() {
    _motDePasse.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _sauvegarder() async {
    if (!_formulaire.currentState!.validate()) return;
    final messages = ScaffoldMessenger.of(context);
    setState(() => _enCours = true);
    var envoyee = false;
    final reussi = await tenter(
      context,
      () async => envoyee = await widget.sauvegarde.sauvegarder(
        motDePasse: _proteger ? _motDePasse.text : null,
      ),
      echec: 'La sauvegarde a échoué. Réessaie.',
    );
    if (!mounted) return;
    setState(() => _enCours = false);
    if (!reussi) return;
    annoncer(
      messages,
      envoyee
          ? 'Sauvegarde transmise. Vérifie qu’elle est bien arrivée.'
          : 'Aucune sauvegarde faite : rien n’a été choisi.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Sauvegarde')),
      body: SafeArea(
        child: Form(
          key: _formulaire,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListenableBuilder(
                  listenable: widget.sauvegarde,
                  builder: (context, _) =>
                      Text(switch (widget.sauvegarde.derniere) {
                        null => 'Aucune sauvegarde pour le moment',
                        final date =>
                          'Dernière sauvegarde le ${afficherDate(date)}',
                      }, style: textes.titleLarge),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Le fichier contient toute la famille et son historique. '
                  'Garde-le hors de ce téléphone, par exemple sur Google '
                  'Drive.',
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Protéger par un mot de passe'),
                  subtitle: const Text(
                    'Sans lui, le fichier ne s’ouvre pas. Personne ne peut le '
                    'retrouver pour toi : note-le.',
                  ),
                  value: _proteger,
                  onChanged: (v) => setState(() => _proteger = v),
                ),
                if (_proteger) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('mot-de-passe'),
                    controller: _motDePasse,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Mot de passe',
                      helperText: 'Au moins 8 caractères',
                    ),
                    validator: (v) => (v ?? '').length < 8
                        ? 'Il faut au moins 8 caractères'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('confirmation'),
                    controller: _confirmation,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Encore une fois',
                    ),
                    validator: (v) => v != _motDePasse.text
                        ? 'Les deux mots de passe sont différents'
                        : null,
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _enCours ? null : _sauvegarder,
                  child: Text(_enCours ? 'Préparation…' : 'Sauvegarder'),
                ),
                const SizedBox(height: 12),
                if (widget.sauvegarde.peutRestaurer)
                  OutlinedButton(
                    onPressed: _enCours
                        ? null
                        : () => ouvrirRestauration(context, widget.sauvegarde),
                    child: const Text('Restaurer une sauvegarde'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
