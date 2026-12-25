import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/stockage/stockage.dart';

/// Remplace la base du téléphone dans les tests d'écrans.
class StockageMemoire implements Stockage {
  Famille? famille;
  final entrees = <Entree>[];
  bool enPanne = false;

  @override
  Future<Famille?> charger() async => famille;

  @override
  Future<void> enregistrer(Famille famille, List<Entree> entrees) async {
    if (enPanne) throw StateError('stockage plein');
    this.famille = famille;
    this.entrees.addAll(entrees);
  }

  @override
  Future<List<Entree>> historique(String familleId) async =>
      entrees.reversed.toList();
}
