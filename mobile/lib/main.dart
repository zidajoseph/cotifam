import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'accueil/page_accueil.dart';
import 'accueil/page_principale.dart';
import 'codes/gestion_codes.dart';
import 'codes/page_verrou.dart';
import 'cotifam.dart';
import 'ecrans/formulaire.dart';
import 'registre.dart';
import 'stockage/stockage_sqlite.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _demarrer();
}

Future<void> _demarrer() async {
  try {
    final app = Cotifam(await StockageSqlite.ouvrir());
    await app.ouvrir();
    runApp(CotifamApp(app: app));
  } catch (e) {
    debugPrint('Ouverture impossible : $e');
    runApp(PanneApp(reessayer: _demarrer));
  }
}

/// Remplace un écran vide quand les données ne s'ouvrent pas.
class PanneApp extends StatelessWidget {
  const PanneApp({super.key, required this.reessayer});

  final VoidCallback reessayer;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: themeCotifam(),
    home: PageSimple(
      titre: 'Cotifam',
      enfants: [
        const Text(
          'Les données n’ont pas pu s’ouvrir. Ne désinstalle pas '
          'l’application : cela les effacerait.',
        ),
        const Text(
          'Libère un peu de place sur le téléphone, redémarre-le, puis '
          'réessaie.',
        ),
        FilledButton(onPressed: reessayer, child: const Text('Réessayer')),
      ],
    ),
  );
}

class CotifamApp extends StatefulWidget {
  const CotifamApp({super.key, required this.app});

  final Cotifam app;

  @override
  State<CotifamApp> createState() => _CotifamAppState();
}

class _CotifamAppState extends State<CotifamApp> with WidgetsBindingObserver {
  final _navigateur = GlobalKey<NavigatorState>();
  late final _veille = AppLifecycleListener(
    onHide: () => _cacheDepuis ??= _registre.maintenant(),
    onShow: _revenir,
  );
  DateTime? _cacheDepuis;

  /// Dernière personne qui a ouvert l'application.
  String? _personne;

  Registre get _registre => widget.app.registre;

  @override
  void initState() {
    super.initState();
    // Avant celui de MaterialApp, pour recevoir le bouton retour en premier.
    WidgetsBinding.instance.addObserver(this);
    _veille;
    _registre.addListener(_suivre);
  }

  @override
  void dispose() {
    _registre.removeListener(_suivre);
    WidgetsBinding.instance.removeObserver(this);
    _veille.dispose();
    super.dispose();
  }

  void _revenir() {
    final depuis = _cacheDepuis;
    _cacheDepuis = null;
    // Une horloge reculée entre-temps verrouille aussi.
    if (depuis != null) {
      final absence = _registre.maintenant().difference(depuis);
      if (absence.isNegative || absence >= GestionCodes.delaiVerrou) {
        _registre.verrouiller();
      }
    }
    // L'application peut rester ouverte des jours : une nouvelle période a pu
    // commencer.
    widget.app.ouvrir();
  }

  /// Une autre personne ne doit pas retrouver les pages de la précédente.
  void _suivre() {
    if (_registre.donneesOuNul == null || _registre.verrouille) return;
    final personne = _registre.acteur.id;
    if (_personne != null && _personne != personne) {
      _navigateur.currentState?.popUntil((page) => page.isFirst);
    }
    _personne = personne;
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_registre.verrouille) return false;
    // Le bouton retour ne doit pas fermer les pages cachées derrière le code.
    if (!await (_verrou.currentState?.maybePop() ?? Future.value(false))) {
      await SystemNavigator.pop();
    }
    return true;
  }

  final _verrou = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return MaterialApp(
      title: 'Cotifam',
      navigatorKey: _navigateur,
      builder: (context, child) =>
          Verrou(app: app, navigateur: _verrou, child: child!),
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
