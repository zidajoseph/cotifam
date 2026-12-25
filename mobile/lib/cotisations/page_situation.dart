import 'package:material_ui/material_ui.dart';

import '../caisse/modeles.dart';
import '../cotifam.dart';
import '../dates.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import 'calculs.dart';

/// Dispense un membre pour un temps, avec un motif.
class PageDispense extends StatefulWidget {
  const PageDispense({super.key, required this.app, required this.membre});

  final Cotifam app;
  final Membre membre;

  @override
  State<PageDispense> createState() => _PageDispenseState();
}

class _PageDispenseState extends State<PageDispense> {
  final _motif = TextEditingController();

  /// Prochaines fins de période, avec leur nom.
  late final Map<DateTime, String> _fins = {
    for (final p in _periodes()) p.fin: majuscule(p.nom),
  };
  late DateTime? _jusqua = _fins.keys.first;

  List<Periode> _periodes() {
    final f = widget.app.registre.famille;
    final periodes = [...widget.app.registre.donnees.periodes];
    final enCours = periodes.length;
    for (var i = 0; i < 11; i++) {
      periodes.add(periodeSuivante(f, periodes));
    }
    return periodes.sublist(enCours == 0 ? 0 : enCours - 1);
  }

  @override
  void dispose() {
    _motif.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: 'Dispenser ${widget.membre.prenom}',
    bouton: 'Dispenser',
    enregistrer: () => widget.app.cotisations.dispenser(
      widget.membre,
      motif: _motif.text,
      jusqua: _jusqua,
    ),
    champs: [
      const Text(
        'La dispense commence à la période en cours. Les retards plus anciens '
        'restent dus.',
      ),
      ChampTexte(
        key: const ValueKey('motif'),
        titre: 'Motif',
        controleur: _motif,
        aide: 'Par exemple : études, maladie, sans emploi',
      ),
      Interrupteur(
        titre: 'Sans date de fin',
        valeur: _jusqua == null,
        changer: (v) => setState(() => _jusqua = v ? null : _fins.keys.first),
      ),
      if (_jusqua != null)
        ChampChoix<DateTime>(
          titre: 'Dispensé jusqu’à la fin de',
          valeur: _jusqua,
          choix: _fins,
          changer: (v) => setState(() => _jusqua = v),
        ),
    ],
  );
}

/// Retard ou avance d'un membre avant l'arrivée de Cotifam.
class PageReport extends StatefulWidget {
  const PageReport({super.key, required this.app, required this.membre});

  final Cotifam app;
  final Membre membre;

  @override
  State<PageReport> createState() => _PageReportState();
}

class _PageReportState extends State<PageReport> {
  late int _sens = widget.membre.report.sign;
  late final _montant = TextEditingController(
    text: ecrireMontant(widget.membre.report.abs()),
  );

  @override
  void dispose() {
    _montant.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: 'Avant Cotifam',
    bouton: 'Enregistrer',
    enregistrer: () => widget.app.cotisations.changerReport(
      widget.membre,
      _sens * lireMontant(_montant.text),
    ),
    champs: [
      Text(
        'Situation de ${widget.membre.prenom} avant la première période suivie '
        'dans Cotifam. Le solde de la caisse ne change pas.',
      ),
      ChampChoix<int>(
        titre: 'Situation',
        valeur: _sens,
        choix: const {
          0: 'À jour',
          -1: 'Devait encore de l’argent',
          1: 'Avait payé d’avance',
        },
        changer: (v) => setState(() => _sens = v!),
      ),
      if (_sens != 0)
        ChampMontant(
          key: const ValueKey('montant'),
          titre: 'Montant',
          controleur: _montant,
        ),
    ],
  );
}
