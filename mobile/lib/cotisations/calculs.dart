import '../caisse/modeles.dart';
import '../dates.dart';
import '../famille/modeles.dart';

DateTime limiteDe(DateTime debut, int mois, int? jour) {
  final dernierMois = ajouterMois(debut, mois - 1);
  return jour == null
      ? DateTime.utc(dernierMois.year, dernierMois.month + 1, 0)
      : DateTime.utc(dernierMois.year, dernierMois.month, jour);
}

Periode periodeSuivante(Famille f, List<Periode> periodes) {
  final debut = periodes.isEmpty ? f.premierMois : periodes.last.fin;
  return Periode(
    debut: debut,
    mois: f.rythme,
    limite: limiteDe(debut, f.rythme, f.jourEcheance),
  );
}

/// Périodes commencées qui n'existent pas encore.
List<Periode> periodesManquantes(
  Famille f,
  List<Periode> periodes,
  DateTime jour,
) {
  final toutes = [...periodes];
  for (
    var p = periodeSuivante(f, toutes);
    !p.debut.isAfter(jour);
    p = periodeSuivante(f, toutes)
  ) {
    toutes.add(p);
  }
  return toutes.sublist(periodes.length);
}

/// Échéances qui manquent pour les périodes données.
List<Echeance> echeancesManquantes(
  Famille f,
  List<Periode> periodes,
  List<Echeance> echeances,
) {
  final connues = {for (final e in echeances) (e.membreId, e.debut)};
  return [
    for (final p in periodes)
      for (final m in f.membres)
        if (!connues.contains((m.id, p.debut)) &&
            (m.cotiseDepuis == null || p.fin.isAfter(m.cotiseDepuis!)) &&
            (m.partiLe == null || !jourDe(m.partiLe!).isBefore(p.debut)))
          Echeance(
            membreId: m.id,
            debut: p.debut,
            montant: f.paliers[m.palier] ?? 0,
            dispense:
                m.dispenseJusqua != null && p.debut.isBefore(m.dispenseJusqua!)
                ? m.dispenseMotif
                : null,
          ),
  ];
}

enum Etat {
  aJour('À jour'),
  enAvance('En avance'),
  dispense('Dispensé'),
  aPayer('À payer'),
  partiel('Partiel'),
  enRetard('En retard');

  const Etat(this.titre);

  final String titre;

  bool get enRegle => index <= dispense.index;
}

/// Une période vue par un membre. [periode] est `null` pour ce qu'il devait
/// avant Cotifam.
class LigneCompte {
  const LigneCompte({
    required this.periode,
    required this.du,
    required this.paye,
    this.dispense,
  });

  final Periode? periode;
  final int du;
  final int paye;
  final String? dispense;

  int get reste => du - paye;

  bool enRetard(DateTime jour) =>
      reste > 0 && (periode == null || jour.isAfter(periode!.limite));
}

/// Situation d'un membre : chaque période et ce qui l'a payée.
class Compte {
  const Compte({
    required this.lignes,
    required this.avance,
    required this.etat,
    required this.retard,
  });

  final List<LigneCompte> lignes;

  /// Argent versé au-delà de tout ce qui est dû.
  final int avance;
  final Etat etat;

  /// Somme des périodes dont la limite est passée.
  final int retard;

  /// Tout ce qui reste dû, période en cours comprise.
  int get reste => lignes.fold(0, (total, l) => total + l.reste);
}

/// Répartit les paiements d'un membre, de la période la plus ancienne à la
/// plus récente.
Compte calculerCompte({
  required Membre membre,
  required List<Periode> periodes,
  required Iterable<Echeance> echeances,
  required int paye,
  required DateTime jour,
}) {
  final parDebut = {for (final e in echeances) e.debut: e};
  var disponible = paye + (membre.report > 0 ? membre.report : 0);
  final lignes = <LigneCompte>[];
  void ajouter(Periode? periode, int du, [String? dispense]) {
    final part = disponible < du ? disponible : du;
    disponible -= part;
    lignes.add(
      LigneCompte(periode: periode, du: du, paye: part, dispense: dispense),
    );
  }

  if (membre.report < 0) ajouter(null, -membre.report);
  for (final p in periodes) {
    if (parDebut[p.debut] case final e?) ajouter(p, e.du, e.dispense);
  }

  final retard = lignes
      .where((l) => l.enRetard(jour))
      .fold(0, (total, l) => total + l.reste);
  final derniere = lignes.lastOrNull;
  return Compte(
    lignes: lignes,
    avance: disponible,
    retard: retard,
    etat: switch (derniere) {
      _ when retard > 0 => Etat.enRetard,
      final l? when l.reste > 0 && l.paye > 0 => Etat.partiel,
      final l? when l.reste > 0 => Etat.aPayer,
      _ when disponible > 0 => Etat.enAvance,
      final l? when l.dispense != null => Etat.dispense,
      _ => Etat.aJour,
    },
  );
}
