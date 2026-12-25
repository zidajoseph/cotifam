import 'package:material_ui/material_ui.dart';

import '../caisse/modeles.dart';
import '../cotifam.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import '../stockage/donnees.dart';
import '../theme.dart';
import 'page_partage.dart';

/// Ce qu'un paiement a soldé : `décembre 2026, janvier 2027`.
String periodesPayees(Donnees d, Operation paiement) {
  final membre = d.famille.membre(paiement.membreId!);
  final avant = d.actives
      .takeWhile((o) => o.id != paiement.id)
      .where(
        (o) => o.type == TypeOperation.cotisation && o.membreId == membre.id,
      )
      .fold(
        membre.report > 0 ? membre.report : 0,
        (total, o) => total + o.montant,
      );
  final apres = avant + paiement.montant;
  final noms = <String>[];
  var cumul = 0;
  for (final l in d.compte(membre, paiement.date).lignes) {
    final debut = cumul;
    cumul += l.du;
    if (l.du > 0 && cumul > avant && debut < apres) {
      noms.add(l.periode?.nom ?? 'retard d’avant Cotifam');
    }
  }
  if (apres > cumul) noms.add('avance');
  return noms.join(', ');
}

/// Page de partage du reçu d'un paiement, avec ou sans le nom.
class PageRecu extends StatelessWidget {
  const PageRecu({
    super.key,
    required this.app,
    required this.paiement,
    this.autres = const [],
  });

  final Cotifam app;
  final Operation paiement;
  final List<Widget> autres;

  @override
  Widget build(BuildContext context) {
    final d = app.registre.donnees;
    return PagePartage(
      titre: 'Reçu',
      fichiers: app.fichiers,
      autres: autres,
      versions: [
        VersionImage(
          nom: 'Avec le nom',
          fichier: 'recu-cotifam',
          aide: 'À envoyer à la personne qui a payé.',
          image: _RecuNominatif(donnees: d, paiement: paiement),
        ),
        VersionImage(
          nom: 'Anonyme',
          fichier: 'cotisation-recue',
          aide:
              'Pour le groupe : ni le nom, ni le montant, qui pourrait '
              'trahir le palier.',
          image: _RecuAnonyme(app: app),
        ),
      ],
    );
  }
}

class _RecuNominatif extends StatelessWidget {
  const _RecuNominatif({required this.donnees, required this.paiement});

  final Donnees donnees;
  final Operation paiement;

  @override
  Widget build(BuildContext context) {
    final f = donnees.famille;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Reçu de paiement, famille ${f.nom}',
          style: const TextStyle(color: Couleurs.texteDoux),
        ),
        const SizedBox(height: 8),
        Text(
          afficherMontant(paiement.montant),
          style: const TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w700,
            color: Couleurs.bordeaux,
          ),
        ),
        Text(
          f.membre(paiement.membreId!).nom,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const Divider(height: 32),
        if (paiement.type == TypeOperation.cotisation)
          LigneImage('Pour', periodesPayees(donnees, paiement)),
        LigneImage('Payé le', afficherJour(paiement.date)),
        if (paiement.origine case final origine?)
          LigneImage('Montant envoyé', origine),
        if (paiement.reference case final reference?)
          LigneImage('Référence', reference),
        LigneImage('Confirmé par', paiement.auteur),
      ],
    );
  }
}

class _RecuAnonyme extends StatelessWidget {
  const _RecuAnonyme({required this.app});

  final Cotifam app;

  @override
  Widget build(BuildContext context) {
    final bilan = app.bilan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          'Famille ${app.registre.famille.nom}',
          style: const TextStyle(color: Couleurs.texteDoux),
        ),
        const Text(
          'Une cotisation vient d’être reçue. Merci !',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: Couleurs.bordeaux,
          ),
        ),
        if (bilan.periode case final periode?)
          Text(
            '${bilan.enRegle} ${bilan.enRegle > 1 ? 'membres' : 'membre'} sur '
            '${bilan.cotisants} ${bilan.enRegle > 1 ? 'sont' : 'est'} à jour '
            'pour ${periode.nom}.',
          ),
      ],
    );
  }
}
