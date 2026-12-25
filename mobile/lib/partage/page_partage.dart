import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../ecrans/formulaire.dart';
import '../sauvegarde/fichiers.dart';
import '../theme.dart';

/// Image à partager, dans l'une de ses versions.
class VersionImage {
  const VersionImage({
    required this.nom,
    required this.fichier,
    required this.image,
    this.aide,
  });

  final String nom;

  /// Nom du fichier, sans extension.
  final String fichier;
  final Widget image;
  final String? aide;
}

/// Montre une image telle qu'elle sera envoyée, puis ouvre le partage.
class PagePartage extends StatefulWidget {
  const PagePartage({
    super.key,
    required this.titre,
    required this.versions,
    required this.fichiers,
    this.autres = const [],
  });

  final String titre;
  final List<VersionImage> versions;
  final Fichiers fichiers;
  final List<Widget> autres;

  @override
  State<PagePartage> createState() => _PagePartageState();
}

class _PagePartageState extends State<PagePartage> {
  final _cadre = GlobalKey();
  int _choix = 0;
  bool _enCours = false;

  Future<Uint8List> _photographier() async {
    final rendu =
        _cadre.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await rendu.toImage(pixelRatio: 3);
    final octets = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    return octets!.buffer.asUint8List();
  }

  Future<void> _partager() async {
    setState(() => _enCours = true);
    await tenter(context, () async {
      await widget.fichiers.partager(
        '${widget.versions[_choix].fichier}.png',
        await _photographier(),
      );
    }, echec: 'L’image n’a pas pu être partagée.');
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final version = widget.versions[_choix];
    return PageSimple(
      titre: widget.titre,
      enfants: [
        if (widget.versions.length > 1)
          SegmentedButton<int>(
            segments: [
              for (final (i, v) in widget.versions.indexed)
                ButtonSegment(value: i, label: Text(v.nom)),
            ],
            selected: {_choix},
            onSelectionChanged: (s) => setState(() => _choix = s.single),
          ),
        if (version.aide case final aide?) Text(aide),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: Couleurs.rosePale),
          ),
          child: FittedBox(
            child: RepaintBoundary(
              key: _cadre,
              child: _Cadre(child: version.image),
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: _enCours ? null : _partager,
          icon: const Icon(Icons.share_outlined),
          label: const Text('Partager l’image'),
        ),
        ...widget.autres,
      ],
    );
  }
}

/// Fond commun des images. La taille du texte ne suit pas les réglages du
/// téléphone : l'image doit être la même pour tous ceux qui la reçoivent.
class _Cadre extends StatelessWidget {
  const _Cadre({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: Container(
      width: 400,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const BandeTissee(),
          Padding(padding: const EdgeInsets.all(24), child: child),
        ],
      ),
    ),
  );
}

/// Ligne d'une image : un titre et sa valeur.
class LigneImage extends StatelessWidget {
  const LigneImage(this.titre, this.valeur, {super.key});

  final String titre;
  final String valeur;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Text(titre, style: const TextStyle(color: Couleurs.texteDoux)),
        Expanded(
          child: Text(
            valeur,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
