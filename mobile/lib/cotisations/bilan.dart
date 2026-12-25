import '../caisse/modeles.dart';
import '../famille/modeles.dart';
import '../stockage/donnees.dart';
import 'calculs.dart';

/// Situation de toute la famille à un jour donné.
class Bilan {
  Bilan(this._d, this.jour);

  final Donnees _d;
  final DateTime jour;

  /// Période en cours, ou `null` si la première est à venir.
  Periode? get periode => _d.periodes.lastOrNull;

  /// Compte de chaque membre présent, dans l'ordre de la famille.
  late final Map<Membre, Compte> comptes = {
    for (final m in _d.famille.actifs) m: _d.compte(m, jour),
  };

  LigneCompte? ligneEnCours(Membre m) {
    final derniere = comptes[m]?.lignes.lastOrNull;
    return derniere != null && derniere.periode?.debut == periode?.debut
        ? derniere
        : null;
  }

  late final List<LigneCompte> _enCours = [
    for (final m in comptes.keys)
      if (ligneEnCours(m) case final l? when l.dispense == null) l,
  ];

  /// Membres qui doivent cotiser pour la période en cours.
  int get cotisants => _enCours.length;

  /// Ceux qui ont tout payé pour cette période.
  int get enRegle => _enCours.where((l) => l.reste == 0).length;

  int get attendu => _enCours.fold(0, (total, l) => total + l.du);
  int get recu => _enCours.fold(0, (total, l) => total + l.paye);
  int get reste => attendu - recu;

  late final List<Membre> enRetard = [
    for (final MapEntry(key: m, value: c) in comptes.entries)
      if (c.etat == Etat.enRetard) m,
  ];

  /// Dépenses de la caisse commune, frais compris, faites pendant la période.
  int get depense {
    final p = periode;
    if (p == null) return 0;
    return -_d.actives
        .where(
          (o) =>
              o.cagnotteId == null &&
              (o.type == TypeOperation.depense ||
                  o.type == TypeOperation.frais) &&
              !o.date.isBefore(p.debut) &&
              o.date.isBefore(p.fin),
        )
        .fold(0, (total, o) => total + o.montant);
  }
}
