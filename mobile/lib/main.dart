import 'package:material_ui/material_ui.dart';

import 'accueil/page_accueil.dart';
import 'famille/gestion_famille.dart';
import 'famille/page_famille.dart';
import 'sauvegarde/fichiers.dart';
import 'sauvegarde/gestion_sauvegarde.dart';
import 'stockage/stockage_sqlite.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final stockage = await StockageSqlite.ouvrir();
  final gestion = GestionFamille(stockage);
  await gestion.charger();
  runApp(
    CotifamApp(
      gestion: gestion,
      sauvegarde: GestionSauvegarde(
        stockage,
        gestion,
        const FichiersTelephone(),
      ),
    ),
  );
}

class CotifamApp extends StatelessWidget {
  const CotifamApp({
    super.key,
    required this.gestion,
    required this.sauvegarde,
  });

  final GestionFamille gestion;
  final GestionSauvegarde sauvegarde;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cotifam',
      debugShowCheckedModeBanner: false,
      theme: themeCotifam(),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ListenableBuilder(
        listenable: gestion,
        builder: (context, _) => gestion.famille == null
            ? PageAccueil(gestion: gestion, sauvegarde: sauvegarde)
            : PageFamille(gestion: gestion, sauvegarde: sauvegarde),
      ),
    );
  }
}
