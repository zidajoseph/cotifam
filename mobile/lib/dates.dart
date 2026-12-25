/// Les jours sans heure sont en UTC à minuit : un changement d'heure ou de
/// pays ne les décale pas.
DateTime jourDe(DateTime moment) {
  final d = moment.toLocal();
  return DateTime.utc(d.year, d.month, d.day);
}

DateTime moisDe(DateTime jour) => DateTime.utc(jour.year, jour.month);

DateTime ajouterMois(DateTime mois, int nombre) =>
    DateTime.utc(mois.year, mois.month + nombre);

String ecrireJour(DateTime jour) => jour.toIso8601String().substring(0, 10);

DateTime lireJour(String texte) => DateTime.parse('${texte}T00:00:00Z');

String _deux(int n) => n.toString().padLeft(2, '0');

String afficherJour(DateTime jour) =>
    '${_deux(jour.day)}/${_deux(jour.month)}/${jour.year}';

String afficherDate(DateTime moment) {
  final d = moment.toLocal();
  return '${afficherJour(d)} à ${_deux(d.hour)}:${_deux(d.minute)}';
}

const nomsMois = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String afficherMois(DateTime mois) =>
    '${nomsMois[mois.month - 1]} ${mois.year}';

/// Met la première lettre en majuscule.
String majuscule(String texte) =>
    texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);

/// `de Boukary`, `d’Aminata`.
String avecDe(String nom) =>
    RegExp('^[aeiouyàâéèêëîïôœùûh]', caseSensitive: false).hasMatch(nom)
    ? 'd’$nom'
    : 'de $nom';
