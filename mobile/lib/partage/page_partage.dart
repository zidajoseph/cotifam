import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ecrans/formulaire.dart';
import 'exterieur.dart';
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

/// Met une image PNG sur une page de même forme, large comme une feuille A4.
///
/// Le calcul se fait à part, pour ne pas figer l'écran. Cette fonction reste
/// hors de la page : sinon, toute la page partirait avec l'image.
Future<Uint8List> mettreEnPdf(Uint8List png) => Isolate.run(() {
  final image = pw.MemoryImage(png);
  const largeur = 595.0;
  final hauteur = largeur * image.height! / image.width!;
  final document = pw.Document()
    ..addPage(
      pw.Page(
        pageFormat: PdfPageFormat(largeur, hauteur),
        build: (_) => pw.Image(image),
      ),
    );
  return document.save();
});

/// Montre une image telle qu'elle sera envoyée, puis ouvre le partage.
class PagePartage extends StatefulWidget {
  const PagePartage({
    super.key,
    required this.titre,
    required this.versions,
    required this.exterieur,
    this.avant = const [],
    this.autres = const [],
    this.pdf = false,
  });

  final String titre;
  final List<VersionImage> versions;
  final Exterieur exterieur;
  final List<Widget> avant;
  final List<Widget> autres;

  /// Propose aussi un PDF.
  final bool pdf;

  @override
  State<PagePartage> createState() => _PagePartageState();
}

class _PagePartageState extends State<PagePartage> {
  final _cadre = GlobalKey();
  int _choix = 0;
  bool _enCours = false;

  static const _hauteurMax = 4000;

  Future<Uint8List> _photographier() async {
    final rendu =
        _cadre.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // Le tableau d'une grande famille dépasserait ce que beaucoup de
    // téléphones savent dessiner.
    final image = await rendu.toImage(
      pixelRatio: min(3.0, _hauteurMax / rendu.size.height),
    );
    final octets = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    return octets!.buffer.asUint8List();
  }

  Future<void> _partager({bool pdf = false}) async {
    setState(() => _enCours = true);
    await tenter(context, () async {
      final image = await _photographier();
      await widget.exterieur.partager(
        '${widget.versions[_choix].fichier}.${pdf ? 'pdf' : 'png'}',
        pdf ? await mettreEnPdf(image) : image,
      );
    }, echec: 'Le partage n’a pas abouti.');
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final version = widget.versions[_choix];
    return PageSimple(
      titre: widget.titre,
      enfants: [
        ...widget.avant,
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
        if (widget.pdf)
          OutlinedButton.icon(
            onPressed: _enCours ? null : () => _partager(pdf: true),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Partager en PDF'),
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
