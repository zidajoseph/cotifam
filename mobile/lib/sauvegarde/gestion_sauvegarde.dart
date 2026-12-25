import 'package:flutter/foundation.dart';

import '../cotisations/gestion_cotisations.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import '../rappels/gestion_avis.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import '../stockage/stockage.dart';
import 'fichier_sauvegarde.dart';
import '../partage/exterieur.dart';

/// Sauvegarde ouverte et vérifiée, prête à être restaurée.
class Apercu {
  const Apercu({required this.sauvegarde, required this.famille});

  final Sauvegarde sauvegarde;
  final Famille famille;
}

class GestionSauvegarde extends ChangeNotifier {
  GestionSauvegarde(this._registre, this._cotisations, this._exterieur) {
    _registre.addListener(_actualiser);
    _actualiser();
  }

  static const delaiRappel = Duration(days: 7);

  final Registre _registre;
  final GestionCotisations _cotisations;
  final Exterieur _exterieur;

  Stockage get _stockage => _registre.stockage;

  EtatSauvegarde _etat = (derniere: null, change: false);
  Famille? get familleActuelle => _registre.donneesOuNul?.famille;
  DateTime? get derniere => _etat.derniere;

  /// Vrai si des données récentes seraient perdues avec le téléphone.
  bool get aRappeler {
    if (!_etat.change) return false;
    final derniere = _etat.derniere;
    return derniere == null
        ? (_registre.donneesOuNul?.famille.actifs.length ?? 0) > 1
        : _registre.maintenant().difference(derniere) > delaiRappel;
  }

  Future<void> _actualiser() async {
    if (_registre.donneesOuNul == null) return;
    _etat = await _stockage.etatSauvegarde();
    notifyListeners();
  }

  @override
  void dispose() {
    _registre.removeListener(_actualiser);
    super.dispose();
  }

  /// Rend `false` si le menu de partage a été fermé sans rien choisir.
  Future<bool> sauvegarder({String? motDePasse}) async {
    _registre.exiger(Droit.partager);
    final quand = _registre.maintenant();
    final octets = await ecrireSauvegarde(
      Sauvegarde(quand: quand, base: await _stockage.exporter()),
      motDePasse: motDePasse,
    );
    final jour = quand.toLocal().toIso8601String().substring(0, 10);
    if (!await _exterieur.partager('cotifam-$jour.cotifam', octets)) {
      return false;
    }
    await _stockage.noterSauvegarde(quand);
    await _actualiser();
    return true;
  }

  Future<Uint8List?> choisir() => _exterieur.choisir();

  Future<Apercu> lire(Uint8List octets, {String? motDePasse}) async {
    final sauvegarde = await lireSauvegarde(octets, motDePasse: motDePasse);
    return Apercu(
      sauvegarde: sauvegarde,
      famille: await _stockage.examiner(sauvegarde.base),
    );
  }

  bool get peutRestaurer => _registre.peut(Droit.administrer);

  Future<void> restaurer(Apercu apercu) async {
    if (!peutRestaurer) _registre.exiger(Droit.administrer);
    final acteur = _registre.donneesOuNul == null ? null : _registre.acteur.nom;
    final quand = apercu.sauvegarde.quand;
    await _stockage.remplacer(apercu.sauvegarde.base);
    // Les codes sont maintenant ceux de la sauvegarde.
    _registre.verrouiller();
    // La base a changé : les écrans doivent suivre, même après une erreur.
    await _registre.charger();
    await _stockage.noterSauvegarde(quand);
    await _registre.ecrire(
      Changement(famille: _registre.famille, reglages: GestionAvis.oublier),
      ['Données restaurées depuis la sauvegarde du ${afficherDate(quand)}'],
      auteur: acteur,
    );
    await _cotisations.mettreAJour();
  }
}
