import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../famille/champs.dart';
import '../famille/gestion_famille.dart';
import '../famille/modeles.dart';
import '../stockage/stockage.dart';
import 'fichier_sauvegarde.dart';
import 'gestion_sauvegarde.dart';

/// Fait choisir un fichier, demande son mot de passe s'il en a un, puis
/// montre son contenu avant de remplacer quoi que ce soit.
Future<void> ouvrirRestauration(
  BuildContext context,
  GestionSauvegarde sauvegarde,
) async {
  Apercu? apercu;
  await tenter(context, () async {
    final octets = await sauvegarde.choisir();
    if (octets == null) return;
    try {
      if (!sauvegardeProtegee(octets)) {
        apercu = await sauvegarde.lire(octets);
      } else if (context.mounted) {
        apercu = await showDialog<Apercu>(
          context: context,
          builder: (_) =>
              _DialogueMotDePasse(sauvegarde: sauvegarde, octets: octets),
        );
      }
    } on SauvegardeIllisible {
      throw const RegleFamille(
        'Ce fichier n’est pas une sauvegarde de Cotifam, ou il est abîmé.',
      );
    } on SauvegardeTropRecente {
      throw const RegleFamille(
        'Cette sauvegarde vient d’une version plus récente. Mets d’abord '
        'Cotifam à jour.',
      );
    }
  }, echec: 'Le fichier n’a pas pu être ouvert.');
  if (apercu == null || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PageRestauration(sauvegarde: sauvegarde, apercu: apercu!),
    ),
  );
}

class PageRestauration extends StatefulWidget {
  const PageRestauration({
    super.key,
    required this.sauvegarde,
    required this.apercu,
  });

  final GestionSauvegarde sauvegarde;
  final Apercu apercu;

  @override
  State<PageRestauration> createState() => _PageRestaurationState();
}

class _PageRestaurationState extends State<PageRestauration> {
  bool _enCours = false;

  Future<void> _restaurer() async {
    setState(() => _enCours = true);
    final reussi = await tenter(
      context,
      () => widget.sauvegarde.restaurer(widget.apercu),
      echec:
          'La restauration a échoué. Vérifie les données avant de continuer.',
    );
    if (!mounted) return;
    if (reussi) {
      Navigator.of(context).popUntil((page) => page.isFirst);
    } else {
      setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final famille = widget.apercu.famille;
    final actuelle = widget.sauvegarde.familleActuelle;
    final membres = famille.actifs.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Restaurer')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Famille ${famille.nom}', style: textes.headlineSmall),
              const SizedBox(height: 4),
              Text(membres == 1 ? '1 membre' : '$membres membres'),
              Text(
                'Sauvegarde du ${afficherDate(widget.apercu.sauvegarde.quand)}',
              ),
              const SizedBox(height: 24),
              if (actuelle != null) ...[
                Text(
                  'Elle remplacera toutes les données de ce téléphone, famille '
                  '${actuelle.nom} comprise. Ce qui a été saisi depuis cette '
                  'sauvegarde sera perdu.',
                ),
                const SizedBox(height: 24),
              ],
              FilledButton(
                onPressed: _enCours ? null : _restaurer,
                child: Text(
                  actuelle == null
                      ? 'Restaurer cette famille'
                      : 'Remplacer mes données',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _enCours ? null : () => Navigator.of(context).pop(),
                child: const Text('Annuler'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogueMotDePasse extends StatefulWidget {
  const _DialogueMotDePasse({required this.sauvegarde, required this.octets});

  final GestionSauvegarde sauvegarde;
  final Uint8List octets;

  @override
  State<_DialogueMotDePasse> createState() => _DialogueMotDePasseState();
}

class _DialogueMotDePasseState extends State<_DialogueMotDePasse> {
  final _motDePasse = TextEditingController();
  String? _erreur;
  bool _enCours = false;

  @override
  void dispose() {
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _ouvrir() async {
    setState(() => _enCours = true);
    String erreur;
    try {
      final apercu = await widget.sauvegarde.lire(
        widget.octets,
        motDePasse: _motDePasse.text,
      );
      if (mounted) Navigator.of(context).pop(apercu);
      return;
    } on MotDePasseRefuse {
      erreur = 'Mot de passe incorrect, ou fichier abîmé.';
    } on SauvegardeTropRecente {
      erreur = 'Cette sauvegarde vient d’une version plus récente.';
    } catch (_) {
      erreur = 'Ce fichier est abîmé.';
    }
    if (!mounted) return;
    setState(() {
      _enCours = false;
      _erreur = erreur;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sauvegarde protégée'),
      content: TextField(
        key: const ValueKey('mot-de-passe'),
        controller: _motDePasse,
        obscureText: true,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Mot de passe',
          errorText: _erreur,
        ),
        onSubmitted: _enCours ? null : (_) => _ouvrir(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: _enCours ? null : _ouvrir,
          child: Text(_enCours ? 'Ouverture…' : 'Ouvrir'),
        ),
      ],
    );
  }
}
