import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import 'gestion_caisse.dart';
import 'modeles.dart';

/// Prévient si la sortie dépasse l'argent disponible. Rend `false` si la
/// personne préfère revenir en arrière.
Future<bool> accepterSortie(
  BuildContext context,
  Cotifam app, {
  required int sortie,
  required String? numero,
  String? cagnotteId,
  Operation? remplace,
  bool changeLeSolde = true,
}) async {
  final d = app.registre.donnees;
  // Une correction rend d'abord ce que l'ancienne opération avait pris.
  final groupe = remplace == null
      ? const <Operation>[]
      : app.caisse.groupeDe(remplace);
  int rendu(Iterable<Operation> operations) =>
      operations.fold(0, (total, o) => total - o.montant);
  final solde = d.solde(cagnotteId) + rendu(groupe);
  final poche =
      (d.pochesDe(cagnotteId)[numero] ?? 0) +
      rendu(groupe.where((o) => o.numero == numero));
  final lieu = nommerPoche(d.famille, numero);
  final texte = changeLeSolde && sortie > solde
      ? '${cagnotteId == null ? 'La caisse' : 'La cagnotte'} ne contient que '
            '${afficherMontant(solde)}.'
      : sortie > poche
      ? 'Il n’y a que ${afficherMontant(poche)} à cet endroit : $lieu.'
      : null;
  return texte == null ||
      await confirmer(
        context,
        titre: 'Pas assez d’argent',
        texte: '$texte Enregistrer quand même ${afficherMontant(sortie)} ?',
        action: 'Enregistrer quand même',
      );
}

/// Sortie d'argent de la caisse commune, ou de la cagnotte [cagnotteId].
class PageDepense extends StatefulWidget {
  const PageDepense({
    super.key,
    required this.app,
    this.cagnotteId,
    this.remplace,
  });

  final Cotifam app;
  final String? cagnotteId;
  final Operation? remplace;

  @override
  State<PageDepense> createState() => _PageDepenseState();
}

class _PageDepenseState extends State<PageDepense> {
  late final _ancien = widget.remplace;
  late final _cagnotteId = _ancien?.cagnotteId ?? widget.cagnotteId;
  late final _montant = TextEditingController(
    text: ecrireMontant(_ancien?.montant.abs()),
  );
  late final _frais = TextEditingController(
    text: _ancien == null
        ? null
        : ecrireMontant(widget.app.caisse.fraisDe(_ancien)),
  );
  late final _motif = TextEditingController(text: _ancien?.motif);
  late final _beneficiaire = TextEditingController(text: _ancien?.tiers);
  final _correction = TextEditingController();
  late DateTime _date = _ancien?.date ?? widget.app.registre.aujourdhui;
  late String? _numero = _ancien == null
      ? widget.app.caisse.pocheLaPlusRemplie(_cagnotteId)
      : _ancien.numero;
  late String? _photoId = _ancien?.photoId;
  Uint8List? _photo;

  @override
  void dispose() {
    for (final c in [_montant, _frais, _motif, _beneficiaire, _correction]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _prendre({required bool appareil}) => tenter(context, () async {
    final photo = await widget.app.fichiers.photo(appareil: appareil);
    if (photo != null && mounted) setState(() => _photo = photo);
  }, echec: 'La photo n’a pas pu être ajoutée.');

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: _ancien == null ? 'Nouvelle dépense' : 'Corriger la dépense',
    bouton: _ancien == null ? 'Enregistrer la dépense' : 'Corriger',
    confirmer: () => accepterSortie(
      context,
      widget.app,
      sortie: lireMontant(_montant.text) + lireMontant(_frais.text),
      numero: _numero,
      cagnotteId: _cagnotteId,
      remplace: _ancien,
    ),
    enregistrer: () => widget.app.caisse.depenser(
      montant: lireMontant(_montant.text),
      frais: lireMontant(_frais.text),
      date: _date,
      motif: _motif.text,
      beneficiaire: _beneficiaire.text,
      numero: _numero,
      cagnotteId: _cagnotteId,
      photo: _photo,
      photoId: _photoId,
      remplace: _ancien,
      motifCorrection: _ancien == null ? null : _correction.text,
    ),
    champs: [
      ChampMontant(
        key: const ValueKey('montant'),
        titre: 'Montant payé',
        controleur: _montant,
      ),
      ChampTexte(
        key: const ValueKey('motif'),
        titre: 'Motif',
        controleur: _motif,
        aide: 'Par exemple : location de chaises',
      ),
      ChampTexte(
        key: const ValueKey('beneficiaire'),
        titre: 'Bénéficiaire',
        controleur: _beneficiaire,
        facultatif: true,
        majuscules: TextCapitalization.words,
      ),
      ChampJour(
        titre: 'Payé le',
        jour: _date,
        premier: DateTime.utc(2000),
        dernier: widget.app.registre.aujourdhui,
        changer: (d) => setState(() => _date = d),
      ),
      ChampPoche(
        titre: 'Payé avec',
        famille: widget.app.registre.famille,
        poches: widget.app.caisse.poches,
        numero: _numero,
        changer: (n) => setState(() => _numero = n),
      ),
      ChampMontant(
        key: const ValueKey('frais'),
        titre: 'Frais de retrait ou d’envoi',
        controleur: _frais,
        facultatif: true,
      ),
      const TitreSection('Justificatif'),
      if (_photo case final photo?)
        Image.memory(
          photo,
          height: 200,
          semanticLabel: 'Photo du justificatif',
          errorBuilder: (_, _, _) => const Text('Photo illisible.'),
        )
      else if (_photoId != null)
        const Text('La photo déjà enregistrée est gardée.'),
      if (_photo != null || _photoId != null)
        TextButton(
          onPressed: () => setState(() {
            _photo = null;
            _photoId = null;
          }),
          child: const Text('Retirer la photo'),
        ),
      OutlinedButton.icon(
        onPressed: () => _prendre(appareil: true),
        icon: const Icon(Icons.photo_camera_outlined),
        label: const Text('Prendre une photo'),
      ),
      OutlinedButton.icon(
        onPressed: () => _prendre(appareil: false),
        icon: const Icon(Icons.photo_library_outlined),
        label: const Text('Choisir une photo'),
      ),
      if (_ancien != null)
        ChampTexte(
          key: const ValueKey('motif-correction'),
          titre: 'Motif de la correction',
          controleur: _correction,
        ),
    ],
  );
}
