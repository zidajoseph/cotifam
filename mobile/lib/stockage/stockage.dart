import 'dart:typed_data';

import '../famille/modeles.dart';

/// Le fichier n'est pas une sauvegarde de Cotifam, ou il est abîmé.
class SauvegardeIllisible implements Exception {
  const SauvegardeIllisible();
}

/// Les données viennent d'une version plus récente de l'application.
class SauvegardeTropRecente implements Exception {
  const SauvegardeTropRecente();
}

/// Dernière sauvegarde connue, et si des données ont changé depuis.
typedef EtatSauvegarde = ({DateTime? derniere, bool change});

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

  /// Copie complète des données.
  Future<Uint8List> exporter();

  /// Vérifie une copie sans rien remplacer, et rend la famille qu'elle
  /// contient. Lance [SauvegardeIllisible] ou [SauvegardeTropRecente].
  Future<Famille> examiner(Uint8List copie);

  /// Remplace toutes les données par une copie, vérifiée d'abord. En cas
  /// d'échec, les données actuelles restent en place.
  Future<void> remplacer(Uint8List copie);

  Future<EtatSauvegarde> etatSauvegarde();

  Future<void> noterSauvegarde(DateTime quand);
}
