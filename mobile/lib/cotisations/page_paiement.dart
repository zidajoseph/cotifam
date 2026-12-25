import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../caisse/modeles.dart';
import '../caisse/page_operation.dart';
import '../cotifam.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../famille/telephone.dart';
import '../theme.dart';
import 'lecture_sms.dart';

/// Enregistre une cotisation ou une participation à une cagnotte, à la main ou
/// à partir d'un SMS.
/// Avec [remplace], corrige un paiement déjà enregistré.
class PagePaiement extends StatefulWidget {
  const PagePaiement({
    super.key,
    required this.app,
    this.membre,
    this.cagnotteId,
    this.remplace,
  });

  final Cotifam app;
  final Membre? membre;
  final String? cagnotteId;
  final Operation? remplace;

  @override
  State<PagePaiement> createState() => _PagePaiementState();
}

class _PagePaiementState extends State<PagePaiement> {
  late final _famille = widget.app.registre.famille;
  late final _ancien = widget.remplace;
  late String? _cagnotteId = _ancien?.cagnotteId ?? widget.cagnotteId;

  /// Vide si la personne n'est pas membre, `null` si rien n'est choisi.
  late String? _membreId = _ancien == null
      ? widget.membre?.id
      : _ancien.membreId ?? '';
  late final _tiers = TextEditingController(text: _ancien?.tiers);
  late final _montant = TextEditingController(
    text: ecrireMontant(_ancien?.montant),
  );
  late final _reference = TextEditingController(text: _ancien?.reference);
  late final _origine = TextEditingController(text: _ancien?.origine);
  final _motif = TextEditingController();
  late DateTime _date = _ancien?.date ?? widget.app.registre.aujourdhui;
  late String? _numero = _ancien == null ? _pocheHabituelle : _ancien.numero;
  late bool _autreDevise = _ancien?.origine != null;

  /// Numéro lu dans le SMS, et ce que l'écran en dit.
  String? _numeroLu;
  String? _constat;
  bool _retenir = true;

  /// Là où le dernier paiement est arrivé, sinon le premier numéro de dépôt.
  String? get _pocheHabituelle {
    for (final o in widget.app.registre.donnees.actives.reversed) {
      if (o.type == TypeOperation.cotisation) return o.numero;
    }
    return widget.app.caisse.poches.nonNulls.firstOrNull;
  }

  Membre? get _membre =>
      (_membreId ?? '').isEmpty ? null : _famille.membre(_membreId!);

  /// Cagnottes ouvertes, et celle du paiement corrigé.
  late final Map<String, String> _destinations = {
    '': 'Cotisation',
    for (final c in widget.app.registre.donnees.cagnottes)
      if (c.ouverte || c.id == _cagnotteId) c.id: 'Cagnotte ${c.titre}',
  };

  bool get _peutRetenir =>
      _numeroLu != null &&
      _membre != null &&
      !_membre!.numeros.any((n) => n.valeur == _numeroLu);

  @override
  void dispose() {
    for (final c in [_tiers, _montant, _reference, _origine, _motif]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _lireSms() async {
    final lu = await ouvrir<SmsLu>(context, PageSms(app: widget.app));
    if (lu == null || !mounted) return;
    final trouves = reconnaitre(lu, _famille.actifs);
    final numero = lu.numero == null ? null : afficherNumero(lu.numero!);
    setState(() {
      _montant.text = ecrireMontant(lu.montant);
      _reference.text = lu.reference ?? '';
      final jour = lu.date;
      if (jour != null && !jour.isAfter(widget.app.registre.aujourdhui)) {
        _date = jour;
      }
      _numeroLu = lu.numero;
      _retenir = true;
      _numero ??= widget.app.caisse.poches.nonNulls.firstOrNull;
      if (trouves.length == 1) _membreId = trouves.single.id;
      if (trouves.isEmpty && lu.nom != null) _tiers.text = lu.nom!;
      _constat = switch (trouves) {
        [final m] => 'Paiement de ${m.nom}, reconnu grâce au SMS.',
        [_, ...] =>
          'Plusieurs membres correspondent : '
              '${trouves.map((m) => m.prenom).join(', ')}. Choisis la bonne '
              'personne.',
        [] when numero != null =>
          'Le $numero n’est lié à aucun membre. Choisis pour qui ce paiement '
              'est fait.',
        [] => 'Choisis pour qui ce paiement est fait.',
      };
      if (lu.envoi) {
        _constat =
            'Attention, ce SMS semble parler d’un envoi, pas d’un argent '
            'reçu. $_constat';
      }
    });
  }

  Operation? _enregistree;

  Future<void> _enregistrer() async {
    _enregistree = await widget.app.caisse.recevoir(
      membreId: _membre?.id,
      tiers: _tiers.text,
      cagnotteId: _cagnotteId,
      montant: lireMontant(_montant.text),
      date: _date,
      numero: _numero,
      reference: _reference.text,
      origine: _autreDevise ? _origine.text : null,
      retenirNumero: _peutRetenir && _retenir ? _numeroLu : null,
      remplace: _ancien,
      motifCorrection: _ancien == null ? null : _motif.text,
    );
  }

  @override
  Widget build(BuildContext context) => PageFormulaire(
    titre: _ancien == null ? 'Nouveau paiement' : 'Corriger le paiement',
    bouton: _ancien == null ? 'Enregistrer le paiement' : 'Corriger',
    enregistrer: _enregistrer,
    ensuite: () => Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            PageOperation(app: widget.app, operationId: _enregistree!.id),
      ),
    ),
    champs: [
      if (_ancien == null)
        OutlinedButton.icon(
          onPressed: _lireSms,
          icon: const Icon(Icons.sms_outlined),
          label: const Text('Remplir avec un SMS'),
        ),
      if (_constat case final constat?) Encadre(constat),
      if (_destinations.length > 1)
        ChampChoix<String>(
          titre: 'Pour',
          valeur: _cagnotteId ?? '',
          choix: _destinations,
          changer: (v) => setState(() {
            _cagnotteId = v == '' ? null : v;
            if (_cagnotteId == null && _membreId == '') _membreId = null;
          }),
        ),
      ChampChoix<String>(
        key: ValueKey('membre-$_membreId-${_cagnotteId == null}'),
        titre: _cagnotteId == null ? 'Membre' : 'De la part de',
        valeur: _membreId,
        obligatoire: true,
        choix: {
          for (final m in _famille.membres)
            if (m.actif || m.id == _membreId) m.id: m.nom,
          if (_cagnotteId != null) '': 'Une personne hors de la famille',
        },
        changer: (v) => setState(() => _membreId = v),
      ),
      if (_membreId == '')
        ChampTexte(
          key: const ValueKey('tiers'),
          titre: 'Nom de cette personne',
          controleur: _tiers,
          majuscules: TextCapitalization.words,
        ),
      if (_peutRetenir)
        Interrupteur(
          titre: 'Retenir le ${afficherNumero(_numeroLu!)}',
          aide: 'Il sera ajouté à la fiche de ${_membre!.prenom}.',
          valeur: _retenir,
          changer: (v) => setState(() => _retenir = v),
        ),
      ChampMontant(
        key: const ValueKey('montant'),
        titre: 'Montant reçu',
        controleur: _montant,
      ),
      ChampJour(
        titre: 'Reçu le',
        jour: _date,
        premier: DateTime.utc(2000),
        dernier: widget.app.registre.aujourdhui,
        changer: (d) => setState(() => _date = d),
      ),
      ChampPoche(
        key: ValueKey('poche-$_numero'),
        titre: 'Reçu sur',
        famille: _famille,
        poches: widget.app.caisse.poches,
        numero: _numero,
        changer: (n) => setState(() => _numero = n),
      ),
      ChampTexte(
        key: const ValueKey('reference'),
        titre: 'Référence',
        controleur: _reference,
        facultatif: true,
        majuscules: TextCapitalization.characters,
      ),
      Interrupteur(
        titre: 'Payé dans une autre devise',
        aide: 'Le montant reçu en FCFA est celui qui compte.',
        valeur: _autreDevise,
        changer: (v) => setState(() => _autreDevise = v),
      ),
      if (_autreDevise)
        ChampTexte(
          titre: 'Montant envoyé, avec la devise',
          controleur: _origine,
          aide: 'Par exemple : 20 EUR',
        ),
      if (_ancien != null)
        ChampTexte(
          key: const ValueKey('motif-correction'),
          titre: 'Motif de la correction',
          controleur: _motif,
        ),
    ],
  );
}

/// Zone où coller le SMS. Rend ce qui a été lu.
class PageSms extends StatefulWidget {
  const PageSms({super.key, required this.app});

  final Cotifam app;

  @override
  State<PageSms> createState() => _PageSmsState();
}

class _PageSmsState extends State<PageSms> {
  final _sms = TextEditingController();
  String? _erreur;

  @override
  void dispose() {
    _sms.dispose();
    super.dispose();
  }

  Future<void> _coller() async {
    final presse = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    setState(() {
      _erreur = presse?.text == null ? 'Rien à coller : copie le SMS.' : null;
      _sms.text = presse?.text ?? _sms.text;
    });
  }

  void _lire() {
    final lu = lireSms(_sms.text);
    final connue =
        lu?.reference != null &&
        widget.app.registre.donnees.actives.any(
          (o) => o.reference == lu!.reference,
        );
    if (lu != null && !connue) return Navigator.of(context).pop(lu);
    setState(
      () => _erreur = connue
          ? 'Ce SMS a déjà été enregistré. Rien n’a été ajouté.'
          : 'Je ne trouve pas de montant reçu dans ce texte. Vérifie que tu '
                'as copié le SMS en entier.',
    );
  }

  @override
  Widget build(BuildContext context) => PageSimple(
    titre: 'Lire un SMS',
    enfants: [
      const Text(
        'Copie le SMS de dépôt reçu, puis colle-le ici. Cotifam ne lit jamais '
        'tes SMS toute seule.',
      ),
      TextField(
        key: const ValueKey('sms'),
        controller: _sms,
        minLines: 5,
        maxLines: 10,
        decoration: InputDecoration(
          labelText: 'SMS',
          alignLabelWithHint: true,
          errorText: _erreur,
        ),
      ),
      OutlinedButton.icon(
        onPressed: _coller,
        icon: const Icon(Icons.content_paste),
        label: const Text('Coller'),
      ),
      FilledButton(onPressed: _lire, child: const Text('Lire le SMS')),
    ],
  );
}
