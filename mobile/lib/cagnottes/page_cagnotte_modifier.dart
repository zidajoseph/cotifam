import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/champs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../theme.dart';
import 'modeles.dart';

/// Crée une cagnotte, ou modifie [cagnotte].
class PageCagnotteModifier extends StatefulWidget {
  const PageCagnotteModifier({super.key, required this.app, this.cagnotte});

  final Cotifam app;
  final Cagnotte? cagnotte;

  @override
  State<PageCagnotteModifier> createState() => _PageCagnotteModifierState();
}

class _PageCagnotteModifierState extends State<PageCagnotteModifier> {
  late final Famille _famille = widget.app.registre.famille;
  late final _ancienne = widget.cagnotte;
  late final _titre = TextEditingController(text: _ancienne?.titre);
  late final _personne = TextEditingController(text: _ancienne?.personne);
  late final _objectif = TextEditingController(
    text: ecrireMontant(_ancienne?.objectif),
  );

  /// Avec les paliers de la cagnotte, même si la famille n'en a plus.
  late final _montants = {
    for (final code in {..._famille.paliers.keys, ...?_ancienne?.montants.keys})
      code: TextEditingController(
        text: ecrireMontant(_ancienne?.montants[code]),
      ),
  };
  late String? _evenementId = _ancienne?.evenementId;
  late DateTime? _limite = _ancienne?.limite;
  late Participation _participation =
      _ancienne?.participation ?? Participation.libre;

  /// Vide : personne en particulier, ou quelqu'un qui n'est pas membre.
  late String _membreId = _ancienne?.membreId ?? '';
  late Set<String> _participants = {
    ...?_ancienne?.participants.keys,
    if (_ancienne == null)
      for (final m in _famille.actifs) m.id,
  };
  String? _erreurParticipants;

  @override
  void dispose() {
    for (final c in [_titre, _personne, _objectif, ..._montants.values]) {
      c.dispose();
    }
    super.dispose();
  }

  void _choisirPersonne(String? id) => setState(() {
    // On ne demande pas sa part à la personne aidée, sauf choix contraire.
    if (_ancienne == null) {
      if (_membreId.isNotEmpty) _participants.add(_membreId);
      _participants.remove(id);
    }
    _membreId = id!;
  });

  @override
  Widget build(BuildContext context) {
    final aujourdhui = widget.app.registre.aujourdhui;
    final tous = [
      for (final m in _famille.membres)
        if (m.actif || (_ancienne?.participants.containsKey(m.id) ?? false)) m,
    ];
    return PageFormulaire(
      titre: _ancienne == null ? 'Nouvelle cagnotte' : 'Modifier la cagnotte',
      bouton: _ancienne == null ? 'Créer la cagnotte' : 'Enregistrer',
      valider: () {
        setState(
          () => _erreurParticipants = _participants.isEmpty
              ? 'Choisis au moins une personne.'
              : null,
        );
        return _participants.isNotEmpty;
      },
      enregistrer: () => widget.app.cagnottes.enregistrer(
        ancienne: _ancienne,
        titre: _titre.text,
        evenementId: _evenementId!,
        membreId: _membreId.isEmpty ? null : _membreId,
        personne: _personne.text,
        objectif: lireMontant(_objectif.text),
        limite: _limite,
        participation: _participation,
        montants: {
          for (final code
              in _participation == Participation.fixe
                  ? const ['A']
                  : _montants.keys)
            code: lireMontant(_montants[code]!.text),
        },
        participants: _participants,
      ),
      champs: [
        ChampChoix<String>(
          titre: 'Événement',
          valeur: _evenementId,
          obligatoire: true,
          choix: {
            for (final e in widget.app.registre.donnees.evenements)
              if (!e.masque || e.id == _evenementId) e.id: e.nom,
          },
          changer: (v) => setState(() => _evenementId = v),
        ),
        ChampTexte(
          key: const ValueKey('titre'),
          titre: 'Titre',
          controleur: _titre,
          aide: 'Par exemple : Mariage d’Issa',
        ),
        ChampChoix<String>(
          titre: 'Pour qui',
          valeur: _membreId,
          choix: {
            '': 'Autre personne, ou personne en particulier',
            for (final m in _famille.membres)
              if (m.actif || m.id == _membreId) m.id: m.nom,
          },
          changer: _choisirPersonne,
        ),
        if (_membreId.isEmpty)
          ChampTexte(
            titre: 'Nom de la personne',
            controleur: _personne,
            facultatif: true,
            majuscules: TextCapitalization.words,
          ),
        ChampMontant(
          key: const ValueKey('objectif'),
          titre: 'Objectif',
          controleur: _objectif,
          facultatif: true,
        ),
        ChampJour(
          titre: 'Date limite',
          jour: _limite,
          premier: _limite != null && _limite!.isBefore(aujourdhui)
              ? _limite!
              : aujourdhui,
          dernier: DateTime.utc(aujourdhui.year + 3, 12, 31),
          changer: (d) => setState(() => _limite = d),
          effacer: () => setState(() => _limite = null),
        ),
        const TitreSection('Participation'),
        ChampChoix<Participation>(
          titre: 'Montant demandé',
          valeur: _participation,
          choix: {
            for (final p in Participation.values)
              if (p != Participation.paliers ||
                  _famille.parPaliers ||
                  _participation == p)
                p: p.titre,
          },
          changer: (v) => setState(() => _participation = v!),
        ),
        if (_participation == Participation.fixe)
          ChampMontant(
            key: const ValueKey('montant-fixe'),
            titre: 'Montant par personne',
            controleur: _montants['A']!,
          ),
        if (_participation == Participation.paliers)
          for (final code in _montants.keys)
            ChampMontant(
              key: ValueKey('montant-$code'),
              titre: 'Palier $code',
              controleur: _montants[code]!,
            ),
        const TitreSection('Qui participe'),
        Interrupteur(
          titre: 'Tout le monde',
          valeur: _participants.length == tous.length,
          changer: (v) => setState(
            () => _participants = v ? {for (final m in tous) m.id} : {},
          ),
        ),
        if (_erreurParticipants case final erreur?)
          Text(erreur, style: const TextStyle(color: Couleurs.alerte)),
        for (final m in tous)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(m.nom),
            value: _participants.contains(m.id),
            onChanged: (v) => setState(
              () => v! ? _participants.add(m.id) : _participants.remove(m.id),
            ),
          ),
      ],
    );
  }
}
