import 'dart:math';

import '../dates.dart';
import '../famille/modeles.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import 'empreintes.dart';
import 'modeles.dart';

/// Codes des personnes qui partagent ce téléphone. Sans aucun code,
/// l'application s'ouvre directement et tout est permis.
class GestionCodes {
  GestionCodes(this._registre, this._empreintes);

  final Registre _registre;
  final Empreintes _empreintes;

  static const _secours = 'secours';
  static const delaiVerrou = Duration(minutes: 3);

  /// Essais permis avant la première attente.
  static const essaisLibres = 5;
  static const _attenteMax = Duration(hours: 1);

  /// Sans 0, O, 1, I ni L, faciles à confondre.
  static const _alphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

  Map<String, Utilisateur> get _utilisateurs => _registre.donnees.utilisateurs;

  bool aUnCode(Membre m) => _utilisateurs.containsKey(m.id);

  /// Personnes qui peuvent ouvrir l'application.
  List<Membre> get personnes => [
    for (final m in _registre.famille.actifs)
      if (aUnCode(m)) m,
  ];

  List<Membre> get administrateurs => [
    for (final m in personnes)
      if (m.admin) m,
  ];

  /// 30 secondes après [essaisLibres] erreurs, puis le double à chaque fois.
  static Duration attenteApres(int essais) {
    if (essais < essaisLibres) return Duration.zero;
    final secondes = 30 * pow(2, min(essais - essaisLibres, 10)).toInt();
    return Duration(seconds: min(secondes, _attenteMax.inSeconds));
  }

  static String? problemeDeCode(String code) =>
      RegExp(r'^\d{4,8}$').hasMatch(code) ? null : 'Il faut 4 à 8 chiffres';

  /// Ouvre l'application pour cette personne.
  Future<void> ouvrir(String membreId, String code) async {
    await _verifier(membreId, code);
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        utilisateurs: [_utilisateurs[membreId]!.apresEssai(0, null)],
      ),
      const [],
      session: membreId,
    );
  }

  Future<void> _verifier(String membreId, String code) async {
    final u = _utilisateurs[membreId];
    if (u == null) throw const Regle('Cette personne n’a plus de code.');
    final maintenant = _registre.maintenant();
    final reste = u.attente?.difference(maintenant) ?? Duration.zero;
    // Au-delà de l'attente la plus longue, c'est l'horloge du téléphone qui a
    // été corrigée.
    if (reste > Duration.zero && reste <= _attenteMax) {
      throw Regle('Trop d’erreurs. Réessaie dans ${_decrire(reste)}.');
    }
    // L'essai compte avant la réponse : fermer l'application n'y change rien.
    final essais = u.essais + 1;
    final attente = attenteApres(essais);
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        utilisateurs: [
          u.apresEssai(
            essais,
            attente == Duration.zero ? null : maintenant.add(attente),
          ),
        ],
      ),
      const [],
    );
    if (await _empreintes.verifier(code, u.empreinte)) return;
    throw Regle(
      attente == Duration.zero
          ? 'Ce n’est pas le bon code.'
          : 'Ce n’est pas le bon code. Réessaie dans ${_decrire(attente)}.',
    );
  }

  static String _decrire(Duration d) {
    if (d.inSeconds < 60) return '${max(1, d.inSeconds)} s';
    final minutes = (d.inSeconds / 60).ceil();
    return minutes < 60 ? '$minutes min' : '1 heure';
  }

  /// Donne ou remplace le code d'un membre. Pour changer le sien, il faut
  /// l'[ancien]. Rend le code de secours quand c'est le premier code.
  Future<String?> definir(Membre m, String code, {String? ancien}) async {
    final premier = _utilisateurs.isEmpty;
    final existe = aUnCode(m);
    final leSien = existe && !premier && m.id == _registre.acteur.id;
    if (!leSien || _registre.verrouille) _registre.exiger(Droit.administrer);
    if (problemeDeCode(code) case final probleme?) throw Regle(probleme);
    if (!m.actif) throw Regle('${m.nom} ne fait plus partie de la famille.');
    if (premier && !m.admin) {
      throw const Regle(
        'Le premier code doit être celui d’une personne qui administre la '
        'famille.',
      );
    }
    if (leSien) await _verifier(m.id, ancien ?? '');
    final secours = premier ? _nouveauSecours() : null;
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        utilisateurs: [
          Utilisateur(membreId: m.id, empreinte: await _empreintes.creer(code)),
        ],
        reglages: {
          if (secours != null) _secours: await _empreintes.creer(secours),
        },
      ),
      [existe ? 'Code ${avecDe(m.nom)} remplacé' : 'Code créé pour ${m.nom}'],
      // Sinon l'application se fermerait devant la personne qui l'installe.
      session: premier ? m.id : null,
    );
    return secours;
  }

  /// Retire un code. Sans le dernier, l'application s'ouvre à tous.
  Future<void> retirer(Membre m) async {
    _registre.exiger(Droit.administrer);
    final dernier = _utilisateurs.length == 1;
    if (!dernier && administrateurs.every((a) => a.id == m.id)) {
      throw const Regle(
        'Il faut au moins un administrateur avec un code. Retire d’abord les '
        'autres codes.',
      );
    }
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        sansCode: {m.id},
        reglages: {if (dernier) _secours: null},
      ),
      ['Code ${avecDe(m.nom)} retiré'],
    );
  }

  /// Remplace le code de secours, perdu ou vu par quelqu'un d'autre.
  Future<String> changerSecours() async {
    _registre.exiger(Droit.administrer);
    final secours = _nouveauSecours();
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        reglages: {_secours: await _empreintes.creer(secours)},
      ),
      ['Code de secours remplacé'],
    );
    return secours;
  }

  /// Donne un nouveau code à un administrateur qui a oublié le sien. Le code
  /// de secours ne sert qu'une fois : rend le suivant.
  Future<String> depanner({
    required String membreId,
    required String secours,
    required String code,
  }) async {
    final m = administrateurs.where((m) => m.id == membreId).firstOrNull;
    if (m == null) {
      throw const Regle('Choisis une personne qui administre la famille.');
    }
    if (problemeDeCode(code) case final probleme?) throw Regle(probleme);
    // Trop long pour être deviné : pas besoin d'attente ici.
    final empreinte = _registre.donnees.reglages[_secours];
    if (empreinte == null ||
        !await _empreintes.verifier(_nettoyer(secours), empreinte)) {
      throw const Regle('Ce n’est pas le code de secours.');
    }
    final suivant = _nouveauSecours();
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        utilisateurs: [
          Utilisateur(membreId: m.id, empreinte: await _empreintes.creer(code)),
        ],
        reglages: {_secours: await _empreintes.creer(suivant)},
      ),
      ['Code ${avecDe(m.nom)} remplacé avec le code de secours'],
      auteur: m.nom,
      session: m.id,
    );
    return suivant;
  }

  static String _nettoyer(String secours) =>
      secours.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static String _nouveauSecours() {
    final hasard = Random.secure();
    return [
      for (var i = 0; i < 12; i++) _alphabet[hasard.nextInt(_alphabet.length)],
    ].join();
  }

  /// `ABCD EFGH JKMN`, plus facile à recopier.
  static String afficherSecours(String secours) =>
      secours.replaceAllMapped(RegExp('.{4}(?=.)'), (m) => '${m[0]} ');
}
