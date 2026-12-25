import '../famille/modeles.dart';

/// Personne qui ouvre l'application avec son propre code.
class Utilisateur {
  const Utilisateur({
    required this.membreId,
    required this.empreinte,
    this.essais = 0,
    this.attente,
  });

  final String membreId;

  /// Empreinte du code. Le code lui-même n'est écrit nulle part.
  final String empreinte;

  /// Codes faux tapés de suite.
  final int essais;

  /// Aucun code n'est accepté avant ce moment.
  final DateTime? attente;

  Utilisateur apresEssai(int essais, DateTime? attente) => Utilisateur(
    membreId: membreId,
    empreinte: empreinte,
    essais: essais,
    attente: attente,
  );
}

/// `Administre la famille, garde la caisse`.
String decrireRole(Membre m) => switch ((m.admin, m.tresorier)) {
  (true, true) => 'Administre la famille et garde la caisse',
  (true, false) => 'Administre la famille',
  (false, true) => 'Garde la caisse',
  (false, false) => 'Consulte seulement',
};
