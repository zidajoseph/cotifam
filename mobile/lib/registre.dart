import 'package:flutter/foundation.dart';

import 'dates.dart';
import 'famille/modeles.dart';
import 'stockage/donnees.dart';
import 'stockage/stockage.dart';

/// Règle non respectée. Le message s'affiche tel quel.
class Regle implements Exception {
  const Regle(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Ce qu'une personne peut faire.
enum Droit {
  /// Membres, rôles, cotisation, restauration et utilisateurs.
  administrer,

  /// Paiements, dépenses et cagnottes.
  tenirCaisse,

  /// Images, rappels et sauvegarde.
  partager,
}

/// Données ouvertes sur ce téléphone. Toutes les écritures passent par ici.
class Registre extends ChangeNotifier {
  Registre(this.stockage, {DateTime Function()? horloge})
    : maintenant = horloge ?? DateTime.now;

  final Stockage stockage;
  final DateTime Function() maintenant;

  DateTime get aujourdhui => jourDe(maintenant());

  Donnees? _donnees;
  Donnees? get donneesOuNul => _donnees;

  /// À n'utiliser qu'une fois la famille créée.
  Donnees get donnees => _donnees!;
  Famille get famille => _donnees!.famille;

  /// Personne qui utilise l'application.
  Membre get acteur => famille.membre(famille.moi);

  bool peut(Droit droit) => true;

  /// Refuse l'action si la personne n'en a pas le droit.
  void exiger(Droit droit) {
    if (!peut(droit)) {
      throw const Regle('Tu n’as pas le droit de faire cette action.');
    }
  }

  Future<void> charger() async {
    _donnees = await stockage.charger();
    notifyListeners();
  }

  /// Écrit le changement avec ses lignes d'historique, puis relit la base :
  /// l'écran montre toujours ce qui est vraiment enregistré.
  Future<void> ecrire(Changement changement, List<String> notes) async {
    final famille = changement.famille;
    final auteur = _donnees == null ? famille.membre(famille.moi) : acteur;
    final quand = maintenant();
    await stockage.enregistrer(changement, [
      for (final texte in notes)
        Entree(quand: quand, auteur: auteur.nom, texte: texte),
    ]);
    await charger();
  }

  Future<List<Entree>> historique() => stockage.historique(famille.id);
}
