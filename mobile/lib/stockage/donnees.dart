import 'dart:typed_data';

import '../cagnottes/modeles.dart';
import '../caisse/modeles.dart';
import '../codes/modeles.dart';
import '../cotisations/calculs.dart';
import '../famille/modeles.dart';

/// Tout ce que contient la base, sauf l'historique et les photos.
class Donnees {
  Donnees({
    required this.famille,
    this.periodes = const [],
    this.echeances = const [],
    this.operations = const [],
    this.corrections = const {},
    this.cagnottes = const [],
    this.evenements = evenementsPredefinis,
    this.reglages = const {},
    this.utilisateurs = const {},
  });

  final Famille famille;

  /// Dans l'ordre du calendrier, sans trou.
  final List<Periode> periodes;
  final List<Echeance> echeances;

  /// Dans l'ordre d'enregistrement, opérations corrigées comprises.
  final List<Operation> operations;

  /// Corrections, par identifiant de l'opération corrigée.
  final Map<String, Correction> corrections;

  /// Dans l'ordre de création.
  final List<Cagnotte> cagnottes;

  /// Tous les événements, même masqués.
  final List<Evenement> evenements;

  /// Préférences de ce téléphone.
  final Map<String, String> reglages;

  /// Personnes qui ont un code, par identifiant de membre.
  final Map<String, Utilisateur> utilisateurs;

  Cagnotte cagnotte(String id) => cagnottes.firstWhere((c) => c.id == id);
  Evenement evenement(String id) => evenements.firstWhere((e) => e.id == id);

  /// Opérations qui comptent.
  late final List<Operation> actives = [
    for (final o in operations)
      if (!corrections.containsKey(o.id)) o,
  ];

  late final Map<String, List<Echeance>> _echeancesParMembre = _grouper();

  Map<String, List<Echeance>> _grouper() {
    final groupes = <String, List<Echeance>>{};
    for (final e in echeances) {
      (groupes[e.membreId] ??= []).add(e);
    }
    return groupes;
  }

  List<Echeance> echeancesDe(String membreId) =>
      _echeancesParMembre[membreId] ?? const [];

  /// Une ligne par action : une dépense et ses frais n'en font qu'une. Les plus
  /// récentes d'abord, et avec [corrigees] celles qui ne comptent plus.
  List<Operation> principales(String? cagnotteId, {bool corrigees = false}) {
    final liens = <String>{};
    final lignes = [
      for (final o in corrigees ? operations : actives)
        if (o.cagnotteId == cagnotteId &&
            (o.lien == null || liens.add(o.lien!)))
          o,
    ];
    // Le tri de Dart ne garde pas l'ordre des égalités : le rang départage.
    final rangs = {for (final (i, o) in lignes.indexed) o.id: i};
    return lignes..sort((a, b) {
      final parDate = b.date.compareTo(a.date);
      return parDate != 0 ? parDate : rangs[b.id]! - rangs[a.id]!;
    });
  }

  /// Argent de la caisse commune, ou d'une cagnotte.
  int solde([String? cagnotteId]) => actives
      .where((o) => o.cagnotteId == cagnotteId)
      .fold(0, (total, o) => total + o.montant);

  /// Argent présent sur chaque numéro, `null` pour les espèces, caisse
  /// commune et cagnottes réunies.
  late final Map<String?, int> poches = _poches(actives);

  /// Comme [poches], pour la caisse commune ou une seule cagnotte.
  Map<String?, int> pochesDe(String? cagnotteId) =>
      _poches(actives.where((o) => o.cagnotteId == cagnotteId));

  static Map<String?, int> _poches(Iterable<Operation> operations) {
    final soldes = <String?, int>{};
    for (final o in operations) {
      soldes[o.numero] = (soldes[o.numero] ?? 0) + o.montant;
    }
    return soldes;
  }

  late final Map<String, int> _cotise = _totaliser();

  Map<String, int> _totaliser() {
    final totaux = <String, int>{};
    for (final o in actives) {
      if (o.type != TypeOperation.cotisation) continue;
      totaux[o.membreId!] = (totaux[o.membreId!] ?? 0) + o.montant;
    }
    return totaux;
  }

  Compte compte(Membre membre, DateTime jour) => calculerCompte(
    membre: membre,
    periodes: periodes,
    echeances: echeancesDe(membre.id),
    paye: _cotise[membre.id] ?? 0,
    jour: jour,
  );
}

class Photo {
  const Photo(this.id, this.octets);

  final String id;
  final Uint8List octets;
}

/// Ce qui s'écrit en une seule fois.
class Changement {
  const Changement({
    required this.famille,
    this.refairePeriodes = false,
    this.periodes = const [],
    this.echeances = const [],
    this.operations = const [],
    this.corrections = const [],
    this.photos = const [],
    this.cagnottes = const [],
    this.evenements = const [],
    this.reglages = const {},
    this.utilisateurs = const [],
    this.sansCode = const {},
  });

  final Famille famille;

  /// Efface d'abord toutes les périodes et leurs échéances.
  final bool refairePeriodes;
  final List<Periode> periodes;

  /// Échéances à ajouter ou à remplacer.
  final List<Echeance> echeances;
  final List<Operation> operations;
  final List<Correction> corrections;
  final List<Photo> photos;

  /// Cagnottes et événements à ajouter ou à remplacer.
  final List<Cagnotte> cagnottes;
  final List<Evenement> evenements;

  /// Préférences à changer, ou à oublier si la valeur est `null`.
  final Map<String, String?> reglages;

  /// Codes à ajouter ou à remplacer.
  final List<Utilisateur> utilisateurs;

  /// Membres dont le code disparaît.
  final Set<String> sansCode;
}
