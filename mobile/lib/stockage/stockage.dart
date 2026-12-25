import 'dart:typed_data';

import '../famille/modeles.dart';
import 'donnees.dart';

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
  Future<Donnees?> charger();

  /// Écrit le changement et ses lignes d'historique en une seule fois : tout passe, ou rien ne
  /// change.
  Future<void> enregistrer(Changement changement, List<Entree> entrees);

  /// Rend `null` si la photo n'existe pas.
  Future<Uint8List?> lirePhoto(String id);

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
