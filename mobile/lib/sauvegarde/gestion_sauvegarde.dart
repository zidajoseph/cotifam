import 'package:flutter/foundation.dart';

import '../famille/gestion_famille.dart';
import '../famille/modeles.dart';
import '../stockage/stockage.dart';
import 'fichier_sauvegarde.dart';
import 'fichiers.dart';

/// Sauvegarde ouverte et vérifiée, prête à être restaurée.
class Apercu {
  const Apercu({required this.sauvegarde, required this.famille});

  final Sauvegarde sauvegarde;
  final Famille famille;
}

class GestionSauvegarde extends ChangeNotifier {
  GestionSauvegarde(
    this._stockage,
    this._gestion,
    this._fichiers, {
    DateTime Function()? horloge,
  }) : _maintenant = horloge ?? DateTime.now {
    _gestion.addListener(_actualiser);
    _actualiser();
  }

  static const delaiRappel = Duration(days: 7);

  final Stockage _stockage;
  final GestionFamille _gestion;
  final Fichiers _fichiers;
  final DateTime Function() _maintenant;

  EtatSauvegarde _etat = (derniere: null, change: false);
  Famille? get familleActuelle => _gestion.famille;
  DateTime? get derniere => _etat.derniere;

  /// Vrai si des données récentes seraient perdues avec le téléphone.
  bool get aRappeler {
    if (!_etat.change) return false;
    final derniere = _etat.derniere;
    return derniere == null
        ? (_gestion.famille?.actifs.length ?? 0) > 1
        : _maintenant().difference(derniere) > delaiRappel;
  }

  Future<void> _actualiser() async {
    if (_gestion.famille == null) return;
    _etat = await _stockage.etatSauvegarde();
    notifyListeners();
  }

  @override
  void dispose() {
    _gestion.removeListener(_actualiser);
    super.dispose();
  }

  /// Rend `false` si le menu de partage a été fermé sans rien choisir.
  Future<bool> sauvegarder({String? motDePasse}) async {
    final quand = _maintenant();
    final octets = await ecrireSauvegarde(
      Sauvegarde(quand: quand, base: await _stockage.exporter()),
      motDePasse: motDePasse,
    );
    final jour = quand.toLocal().toIso8601String().substring(0, 10);
    if (!await _fichiers.partager('cotifam-$jour.cotifam', octets)) {
      return false;
    }
    await _stockage.noterSauvegarde(quand);
    await _actualiser();
    return true;
  }

  Future<Uint8List?> choisir() => _fichiers.choisir();

  Future<Apercu> lire(Uint8List octets, {String? motDePasse}) async {
    final sauvegarde = await lireSauvegarde(octets, motDePasse: motDePasse);
    return Apercu(
      sauvegarde: sauvegarde,
      famille: await _stockage.examiner(sauvegarde.base),
    );
  }

  Future<void> restaurer(Apercu apercu) async {
    final quand = apercu.sauvegarde.quand;
    await _stockage.remplacer(apercu.sauvegarde.base);
    try {
      await _stockage.noterSauvegarde(quand);
      final famille = (await _stockage.charger())!;
      await _stockage.enregistrer(famille, [
        Entree(
          quand: _maintenant(),
          auteur: famille.membres.firstWhere((m) => m.id == famille.moi).nom,
          texte:
              'Données restaurées depuis la sauvegarde du '
              '${afficherDate(quand)}',
        ),
      ]);
    } finally {
      // La base a changé : les écrans doivent suivre, même après une erreur.
      await _gestion.charger();
    }
  }
}
