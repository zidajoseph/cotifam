import 'cagnottes/gestion_cagnottes.dart';
import 'caisse/gestion_caisse.dart';
import 'cotisations/bilan.dart';
import 'cotisations/gestion_cotisations.dart';
import 'famille/gestion_famille.dart';
import 'registre.dart';
import 'sauvegarde/fichiers.dart';
import 'sauvegarde/gestion_sauvegarde.dart';
import 'stockage/stockage.dart';

/// Assemble les parties de l'application. Les écrans reçoivent cet objet.
class Cotifam {
  Cotifam(
    Stockage stockage, {
    this.fichiers = const FichiersTelephone(),
    DateTime Function()? horloge,
  }) : registre = Registre(stockage, horloge: horloge);

  final Fichiers fichiers;
  final Registre registre;
  late final cotisations = GestionCotisations(registre);
  late final famille = GestionFamille(registre, cotisations);
  late final caisse = GestionCaisse(registre);
  late final cagnottes = GestionCagnottes(registre, caisse);
  late final sauvegarde = GestionSauvegarde(registre, cotisations, fichiers);

  Bilan get bilan => Bilan(registre.donnees, registre.aujourdhui);

  /// À appeler à l'ouverture, et au retour dans l'application.
  Future<void> ouvrir() async {
    if (registre.donneesOuNul == null) await registre.charger();
    await cotisations.mettreAJour();
  }
}
