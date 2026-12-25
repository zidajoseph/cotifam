import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import 'modeles.dart';

/// Argent déjà présent dans la caisse au début.
class PageSoldeDepart extends StatefulWidget {
  const PageSoldeDepart({super.key, required this.app, this.remplace});

  final Cotifam app;
  final Operation? remplace;

  @override
  State<PageSoldeDepart> createState() => _PageSoldeDepartState();
}

class _PageSoldeDepartState extends State<PageSoldeDepart> {
  late final _ancien = widget.remplace;
  late final _montant = TextEditingController(
    text: ecrireMontant(_ancien?.montant),
  );
  final _correction = TextEditingController();
  late DateTime _date = _ancien?.date ?? widget.app.registre.aujourdhui;
  late String? _numero = _ancien?.numero;

  @override
  void dispose() {
    _montant.dispose();
    _correction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: 'Solde de départ',
    bouton: _ancien == null ? 'Enregistrer' : 'Corriger',
    enregistrer: () => widget.app.caisse.noterSoldeDepart(
      montant: lireMontant(_montant.text),
      date: _date,
      numero: _numero,
      remplace: _ancien,
      motifCorrection: _ancien == null ? null : _correction.text,
    ),
    champs: [
      const Text(
        'Indique l’argent que la caisse contenait déjà avant Cotifam. S’il '
        'est à plusieurs endroits, recommence pour chacun.',
      ),
      ChampMontant(
        key: const ValueKey('montant'),
        titre: 'Montant',
        controleur: _montant,
      ),
      ChampPoche(
        titre: 'Où se trouve cet argent',
        famille: widget.app.registre.famille,
        poches: widget.app.caisse.poches,
        numero: _numero,
        changer: (n) => setState(() => _numero = n),
      ),
      ChampJour(
        titre: 'Compté le',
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
