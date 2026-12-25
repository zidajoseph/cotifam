import 'package:material_ui/material_ui.dart';

import 'accueil/page_accueil.dart';
import 'famille/gestion_famille.dart';
import 'famille/page_famille.dart';
import 'stockage/stockage_sqlite.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final gestion = GestionFamille(await StockageSqlite.ouvrir());
  await gestion.charger();
  runApp(CotifamApp(gestion: gestion));
}

class CotifamApp extends StatelessWidget {
  const CotifamApp({super.key, required this.gestion});

  final GestionFamille gestion;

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
            ? PageAccueil(gestion: gestion)
            : PageFamille(gestion: gestion),
      ),
    );
  }
}
