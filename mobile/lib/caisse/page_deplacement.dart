import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import 'modeles.dart';
import 'page_depense.dart';

/// Retrait en espèces, dépôt, ou passage d'un numéro à un autre.
class PageDeplacement extends StatefulWidget {
  const PageDeplacement({super.key, required this.app, this.remplace});

  final Cotifam app;
  final Operation? remplace;

  @override
  State<PageDeplacement> createState() => _PageDeplacementState();
}

class _PageDeplacementState extends State<PageDeplacement> {
  late final _ancien = widget.remplace;
  late final _montant = TextEditingController(
    text: ecrireMontant(_ancien?.montant.abs()),
  );
  late final _frais = TextEditingController(
    text: _ancien == null
        ? null
        : ecrireMontant(widget.app.caisse.fraisDe(_ancien)),
  );
  final _correction = TextEditingController();
  late DateTime _date = _ancien?.date ?? widget.app.registre.aujourdhui;
  late String? _de = _ancien == null
      ? widget.app.caisse.pocheLaPlusRemplie(null)
      : _ancien.numero;
  late String? _vers = _ancien == null
      ? widget.app.caisse.poches.where((p) => p != _de).firstOrNull
      : widget.app.caisse
            .groupeDe(_ancien)
            .firstWhere(
              (o) => o.type == TypeOperation.deplacement && o.montant > 0,
            )
            .numero;

  @override
  void dispose() {
    for (final c in [_montant, _frais, _correction]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: _ancien == null ? 'Déplacer de l’argent' : 'Corriger le déplacement',
    bouton: _ancien == null ? 'Enregistrer' : 'Corriger',
    confirmer: () => accepterSortie(
      context,
      widget.app,
      sortie: lireMontant(_montant.text) + lireMontant(_frais.text),
      numero: _de,
      remplace: _ancien,
      changeLeSolde: false,
    ),
    enregistrer: () => widget.app.caisse.deplacer(
      montant: lireMontant(_montant.text),
      frais: lireMontant(_frais.text),
      date: _date,
      de: _de,
      vers: _vers,
      remplace: _ancien,
      motifCorrection: _ancien == null ? null : _correction.text,
    ),
    champs: [
      const Text(
        'Pour un retrait en espèces ou un passage d’un numéro à l’autre. Le '
        'solde de la caisse ne change pas, sauf les frais.',
      ),
      ChampPoche(
        titre: 'De',
        famille: widget.app.registre.famille,
        poches: widget.app.caisse.poches,
        numero: _de,
        changer: (n) => setState(() => _de = n),
      ),
      ChampPoche(
        titre: 'Vers',
        famille: widget.app.registre.famille,
        poches: widget.app.caisse.poches,
        numero: _vers,
        changer: (n) => setState(() => _vers = n),
      ),
      ChampMontant(
        key: const ValueKey('montant'),
        titre: 'Montant',
        controleur: _montant,
      ),
      ChampMontant(
        key: const ValueKey('frais'),
        titre: 'Frais',
        controleur: _frais,
        facultatif: true,
        aide: 'Pris en plus, à l’endroit de départ.',
      ),
      ChampJour(
        titre: 'Date',
        jour: _date,
        premier: DateTime.utc(2000),
        dernier: widget.app.registre.aujourdhui,
        changer: (d) => setState(() => _date = d),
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
