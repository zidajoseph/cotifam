import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../dates.dart';
import '../ecrans/champs.dart';
import '../ecrans/formats_saisie.dart';
import '../ecrans/formulaire.dart';
import 'modeles.dart';
import 'telephone.dart';

/// Modifie un membre, ou en ajoute un si [membre] est absent.
class PageMembre extends StatefulWidget {
  const PageMembre({super.key, required this.app, this.membre});

  final Cotifam app;
  final Membre? membre;

  @override
  State<PageMembre> createState() => _PageMembreState();
}

class _PageMembreState extends State<PageMembre> {
  late final Famille _famille = widget.app.registre.famille;
  late final _nom = TextEditingController(text: widget.membre?.nom);
  final _numero = TextEditingController();
  late String _palier = widget.membre?.palier ?? _famille.paliers.keys.last;
  late bool _admin = widget.membre?.admin ?? false;
  late bool _tresorier = widget.membre?.tresorier ?? false;
  late final List<Numero> _numeros = [...?widget.membre?.numeros];
  bool _palierDesMaintenant = false;
  String? _erreurNumero;

  /// Début des périodes où un nouveau membre peut commencer à cotiser.
  late final Map<DateTime, String> _debuts = {
    for (final p in widget.app.registre.donnees.periodes.reversed)
      p.debut: majuscule(p.nom),
    widget.app.cotisations.prochaine.debut: majuscule(
      widget.app.cotisations.prochaine.nom,
    ),
  };
  late DateTime _cotiseDepuis = widget.app.cotisations.rienDePaye
      ? _famille.premierMois
      : widget.app.cotisations.periodeEnCours?.debut ?? _famille.premierMois;

  @override
  void dispose() {
    _nom.dispose();
    _numero.dispose();
    super.dispose();
  }

  /// Ajoute le numéro saisi. Rend `false` s'il est incomplet.
  bool _ajouterNumero() {
    final valeur = normaliserNumero(_numero.text);
    setState(() {
      if (valeur == null) {
        _erreurNumero =
            'Numéro incomplet. Il faut 8 chiffres au Burkina Faso, ou '
            'l’indicatif du pays, par exemple +33.';
        return;
      }
      _erreurNumero = null;
      _numero.clear();
      if (!_numeros.any((n) => n.valeur == valeur)) {
        _numeros.add(Numero(valeur));
      }
    });
    return valeur != null;
  }

  Future<void> _enregistrer() {
    final numeros = [
      for (final n in _numeros) _tresorier ? n : Numero(n.valeur),
    ];
    final membre =
        widget.membre?.copie(
          nom: _nom.text,
          palier: _palier,
          admin: _admin,
          tresorier: _tresorier,
          numeros: numeros,
        ) ??
        Membre(
          id: nouvelId(),
          nom: _nom.text,
          palier: _palier,
          admin: _admin,
          tresorier: _tresorier,
          numeros: numeros,
          cotiseDepuis: _cotiseDepuis == _famille.premierMois
              ? null
              : _cotiseDepuis,
        );
    return widget.app.famille.enregistrerMembre(
      membre,
      palierDesMaintenant: _palierDesMaintenant,
    );
  }

  Future<void> _faireQuitter() async {
    final membre = widget.membre!;
    final accord = await confirmer(
      context,
      titre: 'Retirer ${membre.nom} ?',
      texte:
          'Son nom et ses paiements restent dans l’historique, mais '
          'disparaissent de la liste des membres.',
      action: 'Retirer',
    );
    if (!accord || !mounted) return;
    final reussi = await tenter(
      context,
      () => widget.app.famille.faireQuitter(membre),
    );
    if (reussi && mounted) {
      Navigator.of(context).popUntil((page) => page.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membre = widget.membre;
    final enCours = widget.app.cotisations.periodeEnCours;
    return PageFormulaire(
      titre: membre?.nom ?? 'Nouveau membre',
      bouton: membre == null ? 'Ajouter à la famille' : 'Enregistrer',
      // Un numéro tapé sans toucher « Ajouter » ne doit pas être perdu.
      valider: () => _numero.text.trim().isEmpty || _ajouterNumero(),
      enregistrer: _enregistrer,
      autres: [
        if (membre != null && membre.id != widget.app.registre.acteur.id)
          OutlinedButton(
            onPressed: _faireQuitter,
            child: const Text('Retirer de la famille'),
          ),
      ],
      champs: [
        ChampTexte(
          key: const ValueKey('nom'),
          titre: 'Prénom et nom',
          controleur: _nom,
          majuscules: TextCapitalization.words,
        ),
        if (_famille.parPaliers) ...[
          const TitreSection('Palier'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final MapEntry(key: code, value: montant)
                  in _famille.paliers.entries)
                ChoiceChip(
                  label: Text('$code, ${afficherMontant(montant)}'),
                  selected: _palier == code,
                  onSelected: (_) => setState(() => _palier = code),
                ),
            ],
          ),
          if (membre != null && membre.palier != _palier && enCours != null)
            Interrupteur(
              titre: 'Nouveau palier dès ${enCours.nom}',
              aide: 'Sinon, à partir de la période suivante.',
              valeur: _palierDesMaintenant,
              changer: (v) => setState(() => _palierDesMaintenant = v),
            ),
        ],
        if (membre == null)
          ChampChoix<DateTime>(
            titre: 'Cotise à partir de',
            valeur: _cotiseDepuis,
            choix: _debuts,
            changer: (v) => setState(() => _cotiseDepuis = v!),
          ),
        Interrupteur(
          titre: 'Administre la famille',
          valeur: _admin,
          changer: (v) => setState(() => _admin = v),
        ),
        Interrupteur(
          titre: 'Garde la caisse',
          aide: 'Une seule personne à la fois.',
          valeur: _tresorier,
          changer: (v) => setState(() => _tresorier = v),
        ),
        const TitreSection('Numéros de téléphone'),
        if (_tresorier) const Text('Indique ceux qui reçoivent les dépôts.'),
        for (final (i, n) in _numeros.indexed)
          _LigneNumero(
            key: ValueKey(n.valeur),
            numero: n,
            choisirService: _tresorier,
            changer: (service) => setState(
              () => _numeros[i] = Numero(n.valeur, service: service),
            ),
            retirer: () => setState(() => _numeros.removeAt(i)),
          ),
        TextField(
          key: const ValueKey('numero'),
          controller: _numero,
          keyboardType: TextInputType.phone,
          inputFormatters: [FormatNumero()],
          decoration: InputDecoration(
            labelText: 'Ajouter un numéro',
            errorText: _erreurNumero,
            suffixIcon: TextButton(
              onPressed: _ajouterNumero,
              child: const Text('Ajouter'),
            ),
          ),
          onSubmitted: (_) => _ajouterNumero(),
        ),
      ],
    );
  }
}

class _LigneNumero extends StatelessWidget {
  const _LigneNumero({
    super.key,
    required this.numero,
    required this.choisirService,
    required this.changer,
    required this.retirer,
  });

  final Numero numero;
  final bool choisirService;
  final ValueChanged<String?> changer;
  final VoidCallback retirer;

  @override
  Widget build(BuildContext context) {
    final texte = afficherNumero(numero.valeur);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                texte,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              onPressed: retirer,
              tooltip: 'Retirer le $texte',
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        if (choisirService)
          ChampChoix<String>(
            titre: 'Reçoit les dépôts',
            valeur: numero.service ?? '',
            choix: {'': 'Non', for (final s in servicesDepot) s: s},
            changer: (v) => changer(v == '' ? null : v),
          ),
      ],
    );
  }
}
