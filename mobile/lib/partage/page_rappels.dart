import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../cotisations/calculs.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import '../famille/page_fiche.dart';
import '../famille/telephone.dart';
import '../registre.dart';
import '../theme.dart';
import 'textes.dart';

/// Rappel prêt à partir pour un membre.
typedef Rappel = ({Membre membre, String situation, String texte});

List<Rappel> rappelsCotisation(Cotifam app) {
  final comptes = app.bilan.comptes.entries.toList();
  return [
    // Les retards d'abord.
    for (final retard in [true, false])
      for (final MapEntry(key: m, value: c) in comptes)
        if (!c.etat.enRegle && (c.etat == Etat.enRetard) == retard)
          (
            membre: m,
            situation: decrireCompte(c),
            texte: rappelCotisation(app.registre.famille, m, c),
          ),
  ];
}

List<Rappel> rappelsCagnotte(Cotifam app, String cagnotteId) {
  final bilan = app.cagnottes.bilan(app.registre.donnees.cagnotte(cagnotteId));
  return [
    for (final p in bilan.aRelancer)
      (
        membre: p.membre,
        situation: p.attendu == null
            ? 'N’a pas encore participé'
            : 'Reste ${afficherMontant(p.reste)}',
        texte: rappelCagnotte(app.registre.famille, p, bilan),
      ),
  ];
}

/// Rappels personnels, un par membre qui n'a pas fini de payer.
class PageRappels extends StatefulWidget {
  const PageRappels({super.key, required this.app, this.cagnotteId});

  final Cotifam app;
  final String? cagnotteId;

  @override
  State<PageRappels> createState() => _PageRappelsState();
}

class _PageRappelsState extends State<PageRappels> {
  /// Membres dont le rappel a été ouvert depuis cette page.
  final _ouverts = <String>{};

  Future<void> _ouvrir(Rappel r) async {
    final ouvert = await ouvrir<bool>(
      context,
      PageRappel(app: widget.app, rappel: r),
    );
    if ((ouvert ?? false) && mounted) setState(() => _ouverts.add(r.membre.id));
  }

  @override
  Widget build(BuildContext context) {
    final cagnotteId = widget.cagnotteId;
    final rappels = cagnotteId == null
        ? rappelsCotisation(widget.app)
        : rappelsCagnotte(widget.app, cagnotteId);
    return PageSimple(
      titre: 'Rappels',
      enfants: [
        Text(
          rappels.isEmpty
              ? 'Tout le monde a payé : personne à rappeler.'
              : 'Le message de chacun est déjà écrit. Choisis une personne, '
                    'relis, puis envoie.',
        ),
        for (final r in rappels)
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => _ouvrir(r),
            title: Text(r.membre.nom),
            subtitle: Text(
              _ouverts.contains(r.membre.id)
                  ? '${r.situation}. Rappel ouvert'
                  : r.situation,
            ),
            trailing: Icon(
              _ouverts.contains(r.membre.id)
                  ? Icons.check_circle_outline
                  : Icons.chevron_right,
              color: _ouverts.contains(r.membre.id) ? Couleurs.vert : null,
            ),
          ),
      ],
    );
  }
}

/// Texte à relire avant de l'envoyer. Rend `true` si un envoi a été ouvert.
class PageRappel extends StatefulWidget {
  const PageRappel({super.key, required this.app, required this.rappel});

  final Cotifam app;
  final Rappel rappel;

  @override
  State<PageRappel> createState() => _PageRappelState();
}

class _PageRappelState extends State<PageRappel> {
  late final _texte = TextEditingController(text: widget.rappel.texte);

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _envoyer(String? numero) async {
    final reussi = await tenter(context, () async {
      widget.app.registre.exiger(Droit.partager);
      if (numero == null) {
        await widget.app.exterieur.partagerTexte(_texte.text);
      } else if (!await widget.app.exterieur.whatsapp(numero, _texte.text)) {
        throw const Regle('WhatsApp ne s’est pas ouvert.');
      }
    }, echec: 'WhatsApp ne s’est pas ouvert.');
    if (reussi && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.rappel.membre;
    return PageSimple(
      titre: 'Rappel à ${m.prenom}',
      enfants: [
        TextField(
          key: const ValueKey('message'),
          controller: _texte,
          minLines: 6,
          maxLines: 14,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Message',
            alignLabelWithHint: true,
          ),
        ),
        for (final n in m.numeros)
          FilledButton.icon(
            onPressed: () => _envoyer(n.valeur),
            icon: const Icon(Icons.chat_outlined),
            label: Text('WhatsApp, ${afficherNumero(n.valeur)}'),
          ),
        if (m.numeros.isEmpty)
          Text('${m.prenom} n’a pas de numéro enregistré.'),
        OutlinedButton.icon(
          onPressed: () => _envoyer(null),
          icon: const Icon(Icons.share_outlined),
          label: const Text('Autre application'),
        ),
      ],
    );
  }
}
