import '../dates.dart';

/// Période de cotisation. Une fois commencée, elle ne change plus de durée.
class Periode {
  const Periode({
    required this.debut,
    required this.mois,
    required this.limite,
  });

  final DateTime debut;
  final int mois;

  /// Dernier jour pour payer.
  final DateTime limite;

  /// Premier jour de la période suivante.
  DateTime get fin => ajouterMois(debut, mois);

  /// `décembre 2026`, `janvier à mars 2027`, `année 2027`.
  String get nom {
    final dernier = ajouterMois(debut, mois - 1);
    if (mois == 1) return afficherMois(debut);
    if (mois == 12 && debut.month == 1) return 'année ${debut.year}';
    return debut.year == dernier.year
        ? '${nomsMois[debut.month - 1]} à ${afficherMois(dernier)}'
        : '${afficherMois(debut)} à ${afficherMois(dernier)}';
  }

  /// `de décembre 2026`, `d’avril à juin 2027`, `de l’année 2027`.
  String get nomApresDe {
    if (nom.startsWith('année')) return 'de l’$nom';
    return 'aeiou'.contains(nom[0]) ? 'd’$nom' : 'de $nom';
  }
}

/// Ce qu'un membre doit pour une période. Le montant est figé.
class Echeance {
  const Echeance({
    required this.membreId,
    required this.debut,
    required this.montant,
    this.dispense,
  });

  final String membreId;

  /// Début de la période concernée.
  final DateTime debut;
  final int montant;

  /// Motif de la dispense, si le membre est dispensé.
  final String? dispense;

  int get du => dispense == null ? montant : 0;
}

/// Les noms sont écrits dans la base : ne pas les renommer.
enum TypeOperation {
  soldeDepart('Solde de départ'),
  cotisation('Cotisation'),
  depense('Dépense'),
  frais('Frais'),
  deplacement('Déplacement'),
  contribution('Participation'),
  remise('Remise du reste'),
  transfert('Reste de cagnotte');

  const TypeOperation(this.titre);

  final String titre;
}

/// Mouvement d'argent. Il ne se modifie pas et ne s'efface pas : il se
/// corrige, voir [Correction].
class Operation {
  const Operation({
    required this.id,
    required this.type,
    required this.montant,
    required this.date,
    required this.auteur,
    required this.creeLe,
    this.numero,
    this.membreId,
    this.cagnotteId,
    this.tiers,
    this.motif,
    this.reference,
    this.origine,
    this.photoId,
    this.lien,
  });

  final String id;
  final TypeOperation type;

  /// En FCFA, positif si l'argent entre, négatif s'il sort.
  final int montant;
  final DateTime date;
  final String auteur;
  final DateTime creeLe;

  /// Numéro où se trouve l'argent, ou `null` pour les espèces.
  final String? numero;
  final String? membreId;

  /// Cagnotte concernée, ou `null` pour la caisse commune.
  final String? cagnotteId;

  /// Personne qui n'est pas membre : bénéficiaire ou contributeur.
  final String? tiers;
  final String? motif;
  final String? reference;

  /// Montant payé dans une autre devise, par exemple `20 EUR`.
  final String? origine;
  final String? photoId;

  /// Commun aux opérations enregistrées et corrigées ensemble, comme une
  /// dépense et ses frais.
  final String? lien;
}

/// Opération annulée, ou remplacée par une autre.
class Correction {
  const Correction({
    required this.operationId,
    required this.motif,
    required this.auteur,
    required this.quand,
    this.remplaceePar,
  });

  final String operationId;
  final String? remplaceePar;
  final String motif;
  final String auteur;
  final DateTime quand;
}
