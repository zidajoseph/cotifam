import 'package:material_ui/material_ui.dart';

import 'accueil/page_accueil.dart';
import 'theme.dart';

void main() {
  runApp(const CotifaApp());
}

class CotifaApp extends StatelessWidget {
  const CotifaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cotifa',
      debugShowCheckedModeBanner: false,
      theme: themeCotifa(),
      home: const PageAccueil(),
    );
  }
}
