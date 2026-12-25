import 'dart:math';

/// Services sur lesquels la personne qui garde la caisse reçoit les dépôts.
const servicesDepot = [
  'Orange Money',
  'Moov Money',
  'Telecel Money',
  'Autre service',
];

/// Identifiant unique, créé sur le téléphone. Il restera valable le jour où
/// les données seront partagées entre plusieurs téléphones.
String nouvelId() {
  final hasard = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      hasard.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

class Numero {
  const Numero(this.valeur, {this.service});

  /// Forme rendue par `normaliserNumero`.
  final String valeur;

  /// Service de dépôt, si ce numéro reçoit les cotisations.
  final String? service;
}

class Membre {
  const Membre({
    required this.id,
    required this.nom,
    required this.palier,
    this.admin = false,
    this.tresorier = false,
    this.numeros = const [],
    this.partiLe,
    this.cotiseDepuis,
    this.report = 0,
    this.dispenseJusqua,
    this.dispenseMotif,
  });

  final String id;
  final String nom;
  final String palier;
  final bool admin;
  final bool tresorier;
  final List<Numero> numeros;

  /// Date de départ. Un membre parti reste dans la base, pour l'historique.
  final DateTime? partiLe;

  /// Jour à partir duquel ce membre cotise, ou `null` depuis le début.
  final DateTime? cotiseDepuis;

  /// Situation avant Cotifam : positif s'il avait de l'avance, négatif s'il
  /// avait du retard.
  final int report;

  /// Les périodes qui commencent avant ce jour sont dispensées.
  final DateTime? dispenseJusqua;
  final String? dispenseMotif;

  bool get actif => partiLe == null;

  String get prenom => nom.split(' ').first;

  Membre copie({
    String? nom,
    String? palier,
    bool? admin,
    bool? tresorier,
    List<Numero>? numeros,
    DateTime? partiLe,
    int? report,
  }) => Membre(
    id: id,
    nom: nom ?? this.nom,
    palier: palier ?? this.palier,
    admin: admin ?? this.admin,
    tresorier: tresorier ?? this.tresorier,
    numeros: numeros ?? this.numeros,
    partiLe: partiLe ?? this.partiLe,
    cotiseDepuis: cotiseDepuis,
    report: report ?? this.report,
    dispenseJusqua: dispenseJusqua,
    dispenseMotif: dispenseMotif,
  );

  Membre avecDispense(DateTime? jusqua, String? motif) => Membre(
    id: id,
    nom: nom,
    palier: palier,
    admin: admin,
    tresorier: tresorier,
    numeros: numeros,
    partiLe: partiLe,
    cotiseDepuis: cotiseDepuis,
    report: report,
    dispenseJusqua: jusqua,
    dispenseMotif: motif,
  );
}

class Famille {
  const Famille({
    required this.id,
    required this.nom,
    required this.moi,
    required this.paliers,
    required this.membres,
    required this.premierMois,
    this.rythme = 1,
    this.jourEcheance,
  });

  final String id;
  final String nom;

  /// Identifiant du membre qui utilise ce téléphone.
  final String moi;

  /// Montant en FCFA de chaque palier, pour une période entière. Quand tout le monde cotise la
  /// même somme, il n'y a qu'un palier et les écrans n'en parlent pas.
  final Map<String, int> paliers;

  bool get parPaliers => paliers.length > 1;

  final List<Membre> membres;

  /// Premier jour du premier mois de cotisation.
  final DateTime premierMois;

  /// Nombre de mois d'une période : 1, 3, 6 ou 12.
  final int rythme;

  /// Jour limite dans le dernier mois de la période, de 1 à 28, ou `null`
  /// pour le dernier jour.
  final int? jourEcheance;

  List<Membre> get actifs => membres.where((m) => m.actif).toList();

  Membre membre(String id) => membres.firstWhere((m) => m.id == id);

  Membre? get tresorier => actifs.where((m) => m.tresorier).firstOrNull;

  Famille copie({
    Map<String, int>? paliers,
    List<Membre>? membres,
    String? moi,
  }) => Famille(
    id: id,
    nom: nom,
    moi: moi ?? this.moi,
    paliers: paliers ?? this.paliers,
    membres: membres ?? this.membres,
    premierMois: premierMois,
    rythme: rythme,
    jourEcheance: jourEcheance,
  );

  Famille avecCalendrier({
    required DateTime premierMois,
    required int rythme,
    required int? jourEcheance,
  }) => Famille(
    id: id,
    nom: nom,
    moi: moi,
    paliers: paliers,
    membres: membres,
    premierMois: premierMois,
    rythme: rythme,
    jourEcheance: jourEcheance,
  );
}

/// Ligne de l'historique. Elle ne se modifie pas et ne s'efface pas.
class Entree {
  const Entree({
    required this.quand,
    required this.auteur,
    required this.texte,
  });

  final DateTime quand;
  final String auteur;
  final String texte;
}

/// Garde les chiffres et sépare les milliers : `10000` devient `10 000`.
String espacerMilliers(String texte) => texte
    .replaceAll(RegExp(r'\D'), '')
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '\u00a0');

/// `10000` devient `10 000 F`.
String afficherMontant(int montant) =>
    '${montant < 0 ? '-' : ''}${espacerMilliers('$montant')}\u00a0F';
