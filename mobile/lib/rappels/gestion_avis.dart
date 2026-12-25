import 'package:flutter/foundation.dart';

import '../caisse/modeles.dart';
import '../cagnottes/bilan_cagnotte.dart';
import '../cotisations/bilan.dart';
import '../cotisations/calculs.dart';
import '../dates.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import 'notifications.dart';

/// Notifications avant et après chaque date limite, pour la personne qui
/// tient ce téléphone.
class GestionAvis {
  GestionAvis(this._registre, this._notifications) {
    _registre.addListener(_reprogrammer);
  }

  final Registre _registre;
  final Notifications _notifications;

  static const _reglage = 'avis';
  static const joursAvant = 3;
  static const _heure = 9;

  bool get actifs => _registre.donnees.reglages[_reglage] == 'oui';

  /// Ce qui est réglé sur un téléphone ne vaut pas pour un autre.
  static const Map<String, String?> oublier = {_reglage: null};

  /// Rend `false` si le téléphone refuse les notifications.
  Future<bool> changer({required bool actifs}) async {
    _registre.exiger(Droit.partager);
    if (actifs && !await _notifications.autoriser()) return false;
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        reglages: {_reglage: actifs ? 'oui' : null},
      ),
      const [],
    );
    return true;
  }

  Future<void> _suite = Future.value();

  void _reprogrammer() {
    final d = _registre.donneesOuNul;
    if (d == null) return;
    final avis = actifs ? prevoir(d, _registre.maintenant()) : const <Avis>[];
    if (avis.isEmpty && !_programme) return;
    _programme = avis.isNotEmpty;
    // Une programmation après l'autre : la dernière gagne.
    _suite = _suite.then((_) => _notifications.programmer(avis)).catchError((
      Object e,
    ) {
      debugPrint('Notifications non programmées : $e');
    });
  }

  /// Vrai au départ : une autre ouverture a pu en programmer.
  bool _programme = true;
}

/// Notifications utiles à partir de maintenant, sur un peu plus d'un an.
List<Avis> prevoir(Donnees d, DateTime maintenant) {
  final avis = <Avis>[];
  void ajouter(DateTime jour, String titre, String texte) {
    // Heure du téléphone, pas UTC.
    final quand = DateTime(jour.year, jour.month, jour.day, GestionAvis._heure);
    if (quand.isAfter(maintenant)) {
      avis.add(Avis(quand: quand, titre: titre, texte: texte));
    }
  }

  void entourer(DateTime limite, String titre, int? restants) {
    if (restants == 0) return;
    final qui = switch (restants) {
      null => 'Regarde qui n’a pas encore payé.',
      1 => 'Une personne n’a pas fini de payer.',
      final n => '$n personnes n’ont pas fini de payer.',
    };
    ajouter(
      limite.subtract(const Duration(days: GestionAvis.joursAvant)),
      titre,
      'Date limite le ${afficherJour(limite)}. $qui',
    );
    ajouter(
      limite.add(const Duration(days: 1)),
      titre,
      'La date limite est passée. $qui Les rappels sont prêts.',
    );
  }

  final jour = jourDe(maintenant);
  final bilan = Bilan(d, jour);
  final periodes = [...d.periodes];
  if (periodes.lastOrNull case final p?) {
    final restants = bilan.comptes.values.where((c) => c.reste > 0).length;
    entourer(p.limite, 'Cotisation, ${p.nom}', restants);
  }
  // Les périodes suivantes ne sont pas commencées : personne n'y a encore
  // d'échéance, mais l'application peut rester fermée longtemps.
  final horizon = ajouterMois(moisDe(jour), 13);
  for (
    Periode p = periodeSuivante(d.famille, periodes);
    p.limite.isBefore(horizon);
    p = periodeSuivante(d.famille, periodes)
  ) {
    entourer(p.limite, 'Cotisation, ${p.nom}', null);
    periodes.add(p);
  }
  for (final c in d.cagnottes) {
    if (!c.ouverte || c.limite == null) continue;
    entourer(
      c.limite!,
      'Cagnotte ${c.titre}',
      BilanCagnotte(d, c).aRelancer.length,
    );
  }
  return avis..sort((a, b) => a.quand.compareTo(b.quand));
}
