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
  });

  final String id;
  final String nom;
  final String palier;
  final bool admin;
  final bool tresorier;
  final List<Numero> numeros;

  /// Date de départ. Un membre parti reste dans la base, pour l'historique.
  final DateTime? partiLe;

  bool get actif => partiLe == null;

  Membre copie({
    String? nom,
    String? palier,
    bool? admin,
    bool? tresorier,
    List<Numero>? numeros,
    DateTime? partiLe,
  }) => Membre(
    id: id,
    nom: nom ?? this.nom,
    palier: palier ?? this.palier,
    admin: admin ?? this.admin,
    tresorier: tresorier ?? this.tresorier,
    numeros: numeros ?? this.numeros,
    partiLe: partiLe ?? this.partiLe,
  );
}

class Famille {
  const Famille({
    required this.id,
    required this.nom,
    required this.moi,
    required this.paliers,
    required this.membres,
  });

  final String id;
  final String nom;

  /// Identifiant du membre qui utilise ce téléphone.
  final String moi;

  /// Montant mensuel en FCFA de chaque palier. Quand tout le monde cotise la
  /// même somme, il n'y a qu'un palier et les écrans n'en parlent pas.
  final Map<String, int> paliers;

  bool get parPaliers => paliers.length > 1;

  final List<Membre> membres;

  List<Membre> get actifs => membres.where((m) => m.actif).toList();

  Famille copie({Map<String, int>? paliers, List<Membre>? membres}) => Famille(
    id: id,
    nom: nom,
    moi: moi,
    paliers: paliers ?? this.paliers,
    membres: membres ?? this.membres,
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
String afficherMontant(int montant) => '${espacerMilliers('$montant')}\u00a0F';

String afficherDate(DateTime date) {
  final d = date.toLocal();
  String deux(int n) => n.toString().padLeft(2, '0');
  return '${deux(d.day)}/${deux(d.month)}/${d.year} à '
      '${deux(d.hour)}:${deux(d.minute)}';
}
