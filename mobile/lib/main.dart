import 'package:material_ui/material_ui.dart';

import 'accueil/page_accueil.dart';
import 'theme.dart';

void main() {
  runApp(const CotifamApp());
}

class CotifamApp extends StatelessWidget {
  const CotifamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cotifam',
      debugShowCheckedModeBanner: false,
      theme: themeCotifam(),
      home: const PageAccueil(),
    );
  }
}
