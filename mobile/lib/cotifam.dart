import 'package:flutter/foundation.dart';

import 'cagnottes/gestion_cagnottes.dart';
import 'caisse/gestion_caisse.dart';
import 'codes/empreintes.dart';
import 'codes/gestion_codes.dart';
import 'cotisations/bilan.dart';
import 'cotisations/gestion_cotisations.dart';
import 'famille/gestion_famille.dart';
import 'rappels/gestion_avis.dart';
import 'rappels/notifications.dart';
import 'registre.dart';
import 'partage/exterieur.dart';
import 'sauvegarde/gestion_sauvegarde.dart';
import 'stockage/stockage.dart';

/// Assemble les parties de l'application. Les écrans reçoivent cet objet.
class Cotifam {
  Cotifam(
    Stockage stockage, {
    Exterieur exterieur = const ExterieurTelephone(),
    Notifications? notifications,
    DateTime Function()? horloge,
    Empreintes empreintes = const Empreintes(),
  }) : registre = Registre(stockage, horloge: horloge) {
    this.exterieur = ExterieurControle(registre, exterieur);
    codes = GestionCodes(registre, empreintes);
    avis = GestionAvis(registre, notifications ?? NotificationsTelephone());
  }

  late final Exterieur exterieur;
  final Registre registre;
  late final GestionAvis avis;
  late final GestionCodes codes;
  late final cotisations = GestionCotisations(registre);
  late final famille = GestionFamille(registre, cotisations);
  late final caisse = GestionCaisse(registre);
  late final cagnottes = GestionCagnottes(registre, caisse);
  late final sauvegarde = GestionSauvegarde(registre, cotisations, exterieur);

  /// Code de secours que la personne n'a pas encore noté.
  final secoursAMontrer = ValueNotifier<String?>(null);

  /// Ouvre l'application à un administrateur qui a oublié son code.
  Future<void> depanner({
    required String membreId,
    required String secours,
    required String code,
  }) async => secoursAMontrer.value = await codes.depanner(
    membreId: membreId,
    secours: secours,
    code: code,
  );

  Bilan get bilan => Bilan(registre.donnees, registre.aujourdhui);

  /// À appeler à l'ouverture, et au retour dans l'application.
  Future<void> ouvrir() async {
    if (registre.donneesOuNul == null) await registre.charger();
    try {
      await cotisations.mettreAJour();
    } catch (e) {
      // Téléphone plein, par exemple : les données restent lisibles, et les
      // périodes seront créées à la prochaine ouverture.
      debugPrint('Périodes non créées : $e');
    }
  }
}
