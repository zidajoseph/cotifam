import '../cotisations/gestion_cotisations.dart';
import '../dates.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import '../cotisations/calculs.dart';
import 'modeles.dart';
import 'telephone.dart';

/// Création de la famille et gestion de ses membres.
class GestionFamille {
  GestionFamille(this._registre, this._cotisations);

  final Registre _registre;
  final GestionCotisations _cotisations;

  Future<void> creer({
    required String nom,
    required String monNom,
    required bool jeGardeLaCaisse,
    required Map<String, int> paliers,
    int rythme = 1,
    int? jourEcheance,
    DateTime? premierMois,
  }) async {
    if (_registre.donneesOuNul != null) {
      throw const Regle('La famille existe déjà.');
    }
    final moi = Membre(
      id: nouvelId(),
      nom: _nomValide(monNom),
      palier: paliers.keys.first,
      admin: true,
      tresorier: jeGardeLaCaisse,
    );
    final famille = Famille(
      id: nouvelId(),
      nom: _nomValide(nom),
      moi: moi.id,
      paliers: paliers,
      membres: [moi],
      premierMois: moisDe(premierMois ?? _registre.aujourdhui),
      rythme: rythme,
      jourEcheance: jourEcheance,
    );
    final periodes = periodesManquantes(
      famille,
      const [],
      _registre.aujourdhui,
    );
    await _registre.ecrire(
      Changement(
        famille: famille,
        periodes: periodes,
        echeances: echeancesManquantes(famille, periodes, const []),
      ),
      [
        'Famille ${famille.nom} créée',
        decrireMontants(famille),
        decrireCalendrier(famille),
        if (jeGardeLaCaisse) 'Caisse confiée à ${moi.nom}',
      ],
    );
  }

  /// Ajoute le membre, ou remplace celui qui porte le même identifiant.
  /// [palierDesMaintenant] applique un nouveau palier à la période en cours.
  Future<void> enregistrerMembre(
    Membre saisi, {
    bool palierDesMaintenant = false,
  }) async {
    final f = _registre.famille;
    final membre = saisi.copie(nom: _nomValide(saisi.nom));
    final ancien = f.membres.where((m) => m.id == membre.id).firstOrNull;
    final notes = _differences(ancien, membre, parPaliers: f.parPaliers);
    // Le trésorier peut retenir le numéro lu dans un SMS.
    final seulementNumeros =
        ancien != null &&
        ancien.nom == membre.nom &&
        ancien.palier == membre.palier &&
        ancien.admin == membre.admin &&
        ancien.tresorier == membre.tresorier &&
        ancien.actif == membre.actif;
    if (!seulementNumeros || !_registre.peut(Droit.tenirCaisse)) {
      _registre.exiger(Droit.administrer);
    }
    if (notes.isEmpty) return;

    final membres = [
      for (final m in f.membres)
        if (m.id == membre.id)
          membre
        // Une seule personne garde la caisse.
        else if (membre.tresorier && m.tresorier)
          m.copie(tresorier: false)
        else
          m,
      if (ancien == null) membre,
    ];
    if (!membres.any((m) => m.actif && m.admin)) {
      throw const Regle('Il faut au moins un administrateur.');
    }
    final codes = _registre.donnees.utilisateurs;
    if (codes.isNotEmpty &&
        !membres.any((m) => m.actif && m.admin && codes.containsKey(m.id))) {
      throw const Regle('Il faut au moins un administrateur avec un code.');
    }
    await _registre.ecrire(
      _cotisations.pourMembre(
        f.copie(
          membres: membres,
          // Le téléphone a changé de mains.
          moi: membre.id == f.moi && !membre.actif ? _registre.acteur.id : null,
        ),
        membre,
        desMaintenant: palierDesMaintenant,
      ),
      notes,
    );
  }

  Future<void> faireQuitter(Membre membre) async {
    _registre.exiger(Droit.administrer);
    if (membre.id == _registre.acteur.id) {
      throw const Regle('Tu ne peux pas te retirer toi-même.');
    }
    if (membre.tresorier) {
      throw const Regle('Confie d’abord la caisse à quelqu’un d’autre.');
    }
    await enregistrerMembre(
      membre.copie(partiLe: _registre.maintenant(), admin: false),
    );
  }

  static String _nomValide(String nom) {
    final propre = nom.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (propre.isEmpty) throw const Regle('Le nom est vide.');
    return propre;
  }

  static List<String> _differences(
    Membre? avant,
    Membre apres, {
    required bool parPaliers,
  }) {
    final nom = apres.nom;
    if (avant != null && avant.actif && !apres.actif) {
      return ['$nom quitte la famille'];
    }
    final anciens = {
      for (final n in avant?.numeros ?? const <Numero>[]) n.valeur: n,
    };
    final nouveaux = {for (final n in apres.numeros) n.valeur: n};
    String depot(Numero n) => '${n.service} ${afficherNumero(n.valeur)}';
    return [
      if (avant == null)
        '$nom rejoint la famille'
            '${parPaliers ? ', palier ${apres.palier}' : ''}'
      else ...[
        if (avant.nom != nom) '${avant.nom} s’appelle maintenant $nom',
        if (avant.palier != apres.palier)
          '$nom passe du palier ${avant.palier} au palier ${apres.palier}',
      ],
      if (apres.admin && !(avant?.admin ?? false))
        '$nom peut administrer la famille',
      if (!apres.admin && (avant?.admin ?? false))
        '$nom n’administre plus la famille',
      if (apres.tresorier && !(avant?.tresorier ?? false))
        'Caisse confiée à $nom',
      if (!apres.tresorier && (avant?.tresorier ?? false))
        '$nom ne garde plus la caisse',
      for (final n in nouveaux.values)
        if (!anciens.containsKey(n.valeur) && n.service == null)
          '$nom, numéro ajouté : ${afficherNumero(n.valeur)}',
      for (final n in anciens.values)
        if (!nouveaux.containsKey(n.valeur) && n.service == null)
          '$nom, numéro retiré : ${afficherNumero(n.valeur)}',
      for (final n in nouveaux.values)
        if (n.service != null && anciens[n.valeur]?.service != n.service)
          'Numéro de dépôt ajouté : ${depot(n)}',
      for (final n in anciens.values)
        if (n.service != null && nouveaux[n.valeur]?.service != n.service)
          'Numéro de dépôt retiré : ${depot(n)}',
    ];
  }
}
