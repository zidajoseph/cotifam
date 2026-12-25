import 'package:material_ui/material_ui.dart';

import '../dates.dart';
import '../registre.dart';
import 'modeles.dart';

class PageHistorique extends StatefulWidget {
  const PageHistorique({super.key, required this.registre});

  final Registre registre;

  @override
  State<PageHistorique> createState() => _PageHistoriqueState();
}

class _PageHistoriqueState extends State<PageHistorique> {
  late final Future<List<Entree>> _entrees = widget.registre.historique();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: SafeArea(
        child: FutureBuilder(
          future: _entrees,
          builder: (context, resultat) {
            if (resultat.hasError) {
              return const Center(
                child: Text('L’historique n’a pas pu être lu.'),
              );
            }
            final entrees = resultat.data;
            if (entrees == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView.separated(
              itemCount: entrees.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) => ListTile(
                title: Text(entrees[i].texte),
                subtitle: Text(
                  '${afficherDate(entrees[i].quand)}, '
                  'par ${entrees[i].auteur}',
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
