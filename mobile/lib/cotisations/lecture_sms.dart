import '../famille/modeles.dart';
import '../famille/telephone.dart';

/// Ce qu'un SMS de dépôt dit du paiement. Seul [montant] est toujours connu.
class SmsLu {
  const SmsLu({
    required this.montant,
    this.nom,
    this.numero,
    this.date,
    this.reference,
    this.envoi = false,
  });

  final int montant;
  final String? nom;
  final String? numero;
  final DateTime? date;
  final String? reference;

  /// Le SMS semble annoncer un envoi d'argent, pas une réception.
  final bool envoi;
}

/// Des milliers séparés, ou des chiffres collés, avec des centimes éventuels.
/// Un numéro, une date ou une heure juste avant n'en font pas partie.
const _montant =
    r'(?<![\d/]|\d[:-])'
    r'(\d{1,3}(?:[\s\u00a0\u202f.,]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)'
    r'\s*(?:f\s?\.?\s?cfa|xof|cfa|f\b)';

/// Extrait le paiement d'un SMS collé, ou rend `null` sans montant.
///
/// Les formats varient selon l'opérateur et changent avec le temps : la
/// personne vérifie toujours le résultat avant d'enregistrer.
SmsLu? lireSms(String sms) {
  final texte = sms.replaceAll(RegExp(r'\s+'), ' ');
  String? trouver(String motif, {bool casse = false}) =>
      RegExp(motif, caseSensitive: casse).firstMatch(texte)?.group(1)?.trim();

  // Le montant reçu d'abord. Sinon, le premier qui n'est ni un solde ni des
  // frais.
  var brut = trouver('re[cç]u[^\\d]{0,30}$_montant');
  if (brut == null) {
    for (final m in RegExp(_montant, caseSensitive: false).allMatches(texte)) {
      final debut = m.start < 25 ? 0 : m.start - 25;
      final avant = texte.substring(debut, m.start).toLowerCase();
      if (RegExp(r'solde|frais|commission|bonus').hasMatch(avant)) continue;
      brut = m.group(1);
      break;
    }
  }
  final montant = int.tryParse(
    (brut ?? '')
        .trim()
        .replaceFirst(RegExp(r'[.,]\d{1,2}$'), '')
        .replaceAll(RegExp(r'\D'), ''),
  );
  if (montant == null || montant == 0) return null;

  final numero = trouver(
    r'(?:^|[^\d.+])((?:\+|00)?(?:226\s?)?[02567]\d(?:[\s.-]?\d\d){3})'
    r'(?![\d]|\.\d)',
  );
  final jour = RegExp(r'\b(\d{1,2})[/.-](\d{1,2})[/.-](20\d\d|\d\d)\b')
      .firstMatch(texte);
  final inverse = RegExp(r'\b(20\d\d)-(\d\d)-(\d\d)\b').firstMatch(texte);
  final reference = trouver(
    r'(?:r[ée]f[ée]rence|r[ée]f|trans(?:action)?\s*\.?\s*id|id\s*trans\w*|txn\s*id|\bid)'
    r'\s*(?:est)?\s*[:.]?\s*([A-Z0-9][A-Z0-9.\-]{5,})',
  )?.replaceFirst(RegExp(r'[.\-]+$'), '');

  return SmsLu(
    montant: montant,
    nom: _nom(texte),
    numero: numero == null ? null : normaliserNumero(numero),
    date: inverse != null
        ? _jour(inverse.group(1)!, inverse.group(2)!, inverse.group(3)!)
        : jour == null
        ? null
        : _jour(jour.group(3)!, jour.group(2)!, jour.group(1)!),
    reference: reference?.toUpperCase(),
    envoi:
        RegExp(
          r'\b(envoy|transf[ée]r|pay|retir)[ée](?![a-zà-ÿ])',
          caseSensitive: false,
        ).hasMatch(texte) &&
        !RegExp(r're[cç]u', caseSensitive: false).hasMatch(texte),
  );
}

DateTime? _jour(String annee, String mois, String jour) {
  final a = int.parse(annee);
  final date = DateTime.utc(
    a < 100 ? 2000 + a : a,
    int.parse(mois),
    int.parse(jour),
  );
  // Refuse le 31/02, que Dart décalerait au mois suivant.
  return date.month == int.parse(mois) && date.day == int.parse(jour)
      ? date
      : null;
}

/// Mots en majuscule après `de`, `du` ou un numéro.
String? _nom(String texte) {
  const mot = "[A-ZÀ-Ý][A-Za-zÀ-ÿ'’.-]*";
  for (final motif in [
    '\\b(?:de|du|par|from)\\s+(?:M\\.|Mme|Mr)?\\s*($mot(?:\\s+$mot)*)',
    '\\d\\d[\\s,(]+($mot(?:\\s+$mot)+)',
  ]) {
    for (final m in RegExp(motif).allMatches(texte)) {
      final nom = m
          .group(1)!
          .replaceFirst(
            RegExp(r'\s*\b(FCFA|CFA|XOF|Le|Votre|Nouveau|Ref|Trans)\b.*$'),
            '',
          )
          .replaceFirst(RegExp(r'[.\s]+$'), '');
      final service = RegExp(
        r'orange|moov|telecel|money|flooz|coris|wave',
        caseSensitive: false,
      ).hasMatch(nom);
      if (nom.length > 2 && !service) return nom;
    }
  }
  return null;
}

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
};

/// Mots du nom sans accent ni majuscule, dans l'ordre alphabétique :
/// `SAWADOGO Boukary` et `Boukary Sawadogo` donnent la même chose.
String _cle(String nom) {
  final simple = nom.toLowerCase().split('').map((c) => _accents[c] ?? c);
  final mots = simple
      .join()
      .split(RegExp('[^a-z]+'))
      .where((m) => m.isNotEmpty)
      .toList();
  return (mots..sort()).join(' ');
}

/// Membres à qui le SMS peut correspondre : par le numéro, sinon par le nom.
/// Plusieurs membres peuvent partager un numéro, ou un nom.
List<Membre> reconnaitre(SmsLu sms, List<Membre> membres) {
  final parNumero = [
    for (final m in membres)
      if (sms.numero != null && m.numeros.any((n) => n.valeur == sms.numero)) m,
  ];
  final parNom = [
    for (final m in membres)
      if (sms.nom != null && _cle(m.nom) == _cle(sms.nom!)) m,
  ];
  if (parNumero.length < 2) return parNumero.isEmpty ? parNom : parNumero;
  final precis = parNumero.where(parNom.contains).toList();
  return precis.length == 1 ? precis : parNumero;
}
