import 'package:material_ui/material_ui.dart';

import 'accueil/page_accueil.dart';
import 'accueil/page_principale.dart';
import 'cotifam.dart';
import 'stockage/stockage_sqlite.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = Cotifam(await StockageSqlite.ouvrir());
  await app.ouvrir();
  runApp(CotifamApp(app: app));
}

class CotifamApp extends StatefulWidget {
  const CotifamApp({super.key, required this.app});

  final Cotifam app;

  @override
  State<CotifamApp> createState() => _CotifamAppState();
}

class _CotifamAppState extends State<CotifamApp> {
  // L'application peut rester ouverte des jours : au retour, une nouvelle
  // période a pu commencer.
  late final _veille = AppLifecycleListener(onResume: widget.app.ouvrir);

  @override
  void initState() {
    super.initState();
    _veille;
  }

  @override
  void dispose() {
    _veille.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return MaterialApp(
      title: 'Cotifam',
      debugShowCheckedModeBanner: false,
      theme: themeCotifam(),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ListenableBuilder(
        listenable: app.registre,
        builder: (context, _) => app.registre.donneesOuNul == null
            ? PageAccueil(app: app)
            : PagePrincipale(app: app),
      ),
    );
  }
}
