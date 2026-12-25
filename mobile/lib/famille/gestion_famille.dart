import 'package:flutter/foundation.dart';

import '../stockage/stockage.dart';
import 'modeles.dart';
import 'telephone.dart';

/// Règle de la famille non respectée. Le message s'affiche tel quel.
class RegleFamille implements Exception {
  const RegleFamille(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Famille ouverte sur ce téléphone, avec ses règles.
class GestionFamille extends ChangeNotifier {
  GestionFamille(this._stockage, {DateTime Function()? horloge})
    : _maintenant = horloge ?? DateTime.now;

  final Stockage _stockage;
  final DateTime Function() _maintenant;

  Famille? _famille;
  Famille? get famille => _famille;

  Future<void> charger() async {
    _famille = await _stockage.charger();
    notifyListeners();
  }

  Future<List<Entree>> historique() => _stockage.historique(_famille!.id);

  Future<void> creer({
    required String nom,
    required String monNom,
    required bool jeGardeLaCaisse,
    required Map<String, int> paliers,
  }) async {
    if (_famille != null) throw const RegleFamille('La famille existe déjà.');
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
    );
    await _enregistrer(famille, [
      'Famille ${famille.nom} créée',
      _decrireCotisation(famille),
      if (jeGardeLaCaisse) 'Caisse confiée à ${moi.nom}',
    ]);
  }

  /// Change la cotisation : un seul montant pour tous, ou un par palier.
  Future<void> changerPaliers(Map<String, int> paliers) async {
    final f = _famille!;
    final premier = paliers.keys.first;
    final nouvelle = f.copie(
      paliers: paliers,
      membres: [
        for (final m in f.membres)
          paliers.containsKey(m.palier) ? m : m.copie(palier: premier),
      ],
    );
    await _enregistrer(nouvelle, [
      if (f.parPaliers != nouvelle.parPaliers)
        _decrireCotisation(nouvelle)
      else
        for (final MapEntry(key: code, value: montant) in paliers.entries)
          if (f.paliers[code] != montant)
            '${f.parPaliers ? 'Palier $code' : 'Cotisation mensuelle'} : '
                '${afficherMontant(f.paliers[code] ?? 0)} devient '
                '${afficherMontant(montant)}',
    ]);
  }

  static String _decrireCotisation(Famille f) {
    if (!f.parPaliers) {
      final montant = afficherMontant(f.paliers.values.first);
      return 'Cotisation mensuelle : $montant pour tous';
    }
    final montants = [
      for (final MapEntry(key: code, value: montant) in f.paliers.entries)
        '$code ${afficherMontant(montant)}',
    ].join(', ');
    return 'Cotisation mensuelle par paliers : $montants';
  }

  /// Ajoute le membre, ou remplace celui qui porte le même identifiant.
  Future<void> enregistrerMembre(Membre saisi) async {
    final f = _famille!;
    final membre = saisi.copie(nom: _nomValide(saisi.nom));
    final ancien = f.membres.where((m) => m.id == membre.id).firstOrNull;
    final notes = _differences(ancien, membre, parPaliers: f.parPaliers);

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
      throw const RegleFamille('Il faut au moins un administrateur.');
    }
    await _enregistrer(f.copie(membres: membres), notes);
  }

  Future<void> faireQuitter(Membre membre) async {
    if (membre.id == _famille!.moi) {
      throw const RegleFamille('Tu ne peux pas te retirer toi-même.');
    }
    if (membre.tresorier) {
      throw const RegleFamille('Confie d’abord la caisse à quelqu’un d’autre.');
    }
    await enregistrerMembre(membre.copie(partiLe: _maintenant(), admin: false));
  }

  static String _nomValide(String nom) {
    final propre = nom.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (propre.isEmpty) throw const RegleFamille('Le nom est vide.');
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

  Future<void> _enregistrer(Famille famille, List<String> notes) async {
    if (notes.isEmpty) return;
    final auteur = (_famille ?? famille).membres
        .firstWhere((m) => m.id == famille.moi)
        .nom;
    final quand = _maintenant();
    await _stockage.enregistrer(famille, [
      for (final texte in notes)
        Entree(quand: quand, auteur: auteur, texte: texte),
    ]);
    _famille = famille;
    notifyListeners();
  }
}
