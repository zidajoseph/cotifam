import '../famille/modeles.dart';

/// Endroit où vivent les données. Aujourd'hui une base sur le téléphone, plus
/// tard peut-être un serveur : les écrans ne voient que cette interface.
abstract interface class Stockage {
  /// Rend `null` tant qu'aucune famille n'est créée.
  Future<Famille?> charger();

  /// Enregistre la famille et ajoute les lignes d'historique, en une seule
  /// fois : tout passe, ou rien ne change.
  Future<void> enregistrer(Famille famille, List<Entree> entrees);

  /// Historique, du plus récent au plus ancien.
  Future<List<Entree>> historique(String familleId);
}
