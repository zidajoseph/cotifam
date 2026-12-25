import '../caisse/modeles.dart';
import '../famille/modeles.dart';
import '../stockage/donnees.dart';
import 'modeles.dart';

/// Ce qu'une personne a donné, face à ce qui lui était demandé.
class LigneParticipant {
  const LigneParticipant(this.membre, this.attendu, this.paye);

  final Membre membre;

  /// `null` si la participation est libre.
  final int? attendu;
  final int paye;

  /// Vrai si on peut encore lui rappeler de participer.
  bool get aRelancer => attendu == null ? paye == 0 : paye < attendu!;
  int get reste => attendu == null || paye >= attendu! ? 0 : attendu! - paye;
}

/// Comptes d'une cagnotte.
class BilanCagnotte {
  BilanCagnotte(this._d, this.cagnotte);

  final Donnees _d;
  final Cagnotte cagnotte;

  late final List<Operation> operations = [
    for (final o in _d.actives)
      if (o.cagnotteId == cagnotte.id) o,
  ];

  int _somme(bool Function(Operation o) garder) =>
      operations.where(garder).fold(0, (total, o) => total + o.montant);

  late final int recu = _somme((o) => o.type == TypeOperation.contribution);
  late final int depense = -_somme(
    (o) => o.type == TypeOperation.depense || o.type == TypeOperation.frais,
  );

  /// Remis à la personne concernée à la clôture.
  late final int remis = -_somme((o) => o.type == TypeOperation.remise);

  /// Versé dans la caisse commune, ou négatif si elle a couvert un manque.
  late final int verse = -_somme((o) => o.type == TypeOperation.transfert);
  late final int solde = _somme((_) => true);

  /// Participants prévus, puis membres qui ont donné sans être prévus.
  late final List<LigneParticipant> participants = () {
    final payes = <String, int>{};
    for (final o in operations) {
      if (o.type == TypeOperation.contribution && o.membreId != null) {
        payes[o.membreId!] = (payes[o.membreId!] ?? 0) + o.montant;
      }
    }
    return [
      for (final id in {...cagnotte.participants.keys, ...payes.keys})
        LigneParticipant(
          _d.famille.membre(id),
          cagnotte.participants[id],
          payes[id] ?? 0,
        ),
    ];
  }();

  /// Dons de personnes qui ne sont pas membres.
  late final List<Operation> externes = [
    for (final o in operations)
      if (o.type == TypeOperation.contribution && o.membreId == null) o,
  ];

  int get donateurs =>
      participants.where((p) => p.paye > 0).length +
      {for (final o in externes) o.tiers}.length;

  late final List<LigneParticipant> aRelancer = [
    for (final p in participants)
      if (cagnotte.participants.containsKey(p.membre.id) &&
          p.membre.actif &&
          p.aRelancer)
        p,
  ];

  /// Somme visée : l'objectif, sinon le total demandé, sinon `null`.
  int? get cible {
    if (cagnotte.objectif != null) return cagnotte.objectif;
    final total = cagnotte.participants.values.fold(0, (t, m) => t + (m ?? 0));
    return total == 0 ? null : total;
  }
}
