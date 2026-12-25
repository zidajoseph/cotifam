import 'package:material_ui/material_ui.dart';

import 'champs.dart';
import 'formats_saisie.dart';
import 'gestion_famille.dart';
import 'modeles.dart';
import 'telephone.dart';

/// Fiche d'un membre, ou ajout d'un nouveau membre si [membre] est absent.
class PageMembre extends StatefulWidget {
  const PageMembre({super.key, required this.gestion, this.membre});

  final GestionFamille gestion;
  final Membre? membre;

  @override
  State<PageMembre> createState() => _PageMembreState();
}

class _PageMembreState extends State<PageMembre> {
  final _formulaire = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.membre?.nom);
  final _numero = TextEditingController();
  late String _palier =
      widget.membre?.palier ?? widget.gestion.famille!.paliers.keys.last;
  late bool _admin = widget.membre?.admin ?? false;
  late bool _tresorier = widget.membre?.tresorier ?? false;
  late final List<Numero> _numeros = [...?widget.membre?.numeros];
  String? _erreurNumero;
  bool _enCours = false;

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

  Future<void> _enregistrer() async {
    // Un numéro tapé sans toucher « Ajouter » ne doit pas être perdu.
    final numeroValide = _numero.text.trim().isEmpty || _ajouterNumero();
    if (!_formulaire.currentState!.validate() || !numeroValide) return;
    await _terminer(
      () => widget.gestion.enregistrerMembre(
        Membre(
          id: widget.membre?.id ?? nouvelId(),
          nom: _nom.text,
          palier: _palier,
          admin: _admin,
          tresorier: _tresorier,
          numeros: [
            for (final n in _numeros) _tresorier ? n : Numero(n.valeur),
          ],
        ),
      ),
    );
  }

  Future<void> _faireQuitter() async {
    final membre = widget.membre!;
    final accord = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Retirer ${membre.nom} ?'),
        content: const Text(
          'Son nom reste dans l’historique, mais disparaît de la liste des '
          'membres.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
    if (accord != true || !mounted) return;
    await _terminer(() => widget.gestion.faireQuitter(membre));
  }

  Future<void> _terminer(Future<void> Function() action) async {
    setState(() => _enCours = true);
    final reussi = await tenter(context, action);
    if (!mounted) return;
    if (reussi) {
      Navigator.of(context).pop();
    } else {
      setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final famille = widget.gestion.famille!;
    final membre = widget.membre;
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(membre?.nom ?? 'Nouveau membre')),
      body: SafeArea(
        child: Form(
          key: _formulaire,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('nom'),
                  controller: _nom,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Prénom et nom'),
                  validator: champObligatoire,
                ),
                const SizedBox(height: 24),
                if (famille.parPaliers) ...[
                  Text('Palier', style: textes.titleLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final MapEntry(key: code, value: montant)
                          in famille.paliers.entries)
                        ChoiceChip(
                          label: Text('$code, ${afficherMontant(montant)}'),
                          selected: _palier == code,
                          onSelected: (_) => setState(() => _palier = code),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Administre la famille'),
                  value: _admin,
                  onChanged: (v) => setState(() => _admin = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Garde la caisse'),
                  subtitle: const Text('Une seule personne à la fois.'),
                  value: _tresorier,
                  onChanged: (v) => setState(() => _tresorier = v),
                ),
                const SizedBox(height: 16),
                Text('Numéros de téléphone', style: textes.titleLarge),
                if (_tresorier)
                  const Text('Indique ceux qui reçoivent les dépôts.'),
                const SizedBox(height: 8),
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
                const SizedBox(height: 8),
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
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _enCours ? null : _enregistrer,
                  child: Text(
                    membre == null ? 'Ajouter à la famille' : 'Enregistrer',
                  ),
                ),
                if (membre != null && membre.id != famille.moi) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _enCours ? null : _faireQuitter,
                    child: const Text('Retirer de la famille'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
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
            DropdownButtonFormField<String?>(
              initialValue: numero.service,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Reçoit les dépôts'),
              items: [
                const DropdownMenuItem(child: Text('Non')),
                for (final s in servicesDepot)
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: changer,
            ),
        ],
      ),
    );
  }
}
