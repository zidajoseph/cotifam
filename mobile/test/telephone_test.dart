import 'package:cotifam/famille/formats_saisie.dart';
import 'package:cotifam/famille/telephone.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les écritures d’un même numéro burkinabè se rejoignent', () {
    for (final saisie in [
      '76000001',
      ' 76 00 00 01 ',
      '76-00-00-01',
      '76.00.00.01',
      '226 76 00 00 01',
      '+226 76 00 00 01',
      '0022676000001',
    ]) {
      expect(normaliserNumero(saisie), '76000001', reason: saisie);
    }
  });

  test('un numéro étranger garde son indicatif', () {
    expect(normaliserNumero('+33 6 00 00 00 08'), '+33600000008');
    expect(normaliserNumero('0033 6 00 00 00 08'), '+33600000008');
  });

  test('un numéro incomplet ou illisible est refusé', () {
    for (final saisie in [
      '',
      '7600',
      '760000011',
      '+226 7600',
      '76 00 00 0a',
      '+',
    ]) {
      expect(normaliserNumero(saisie), isNull, reason: saisie);
    }
  });

  String visible(String texte) => texte.replaceAll('\u00a0', ' ');

  test('l’affichage espace les numéros', () {
    for (final (numero, attendu) in [
      ('76000001', '76 00 00 01'),
      ('+33600000008', '+33 6 00 00 00 08'),
      ('+2250700000008', '+225 07 00 00 00 08'),
      ('+12025550108', '+1 20 25 55 01 08'),
      ('22676000001', '226 76 00 00 01'),
      ('760', '76 0'),
      ('+33', '+33'),
      ('+', '+'),
      ('', ''),
    ]) {
      expect(visible(afficherNumero(numero)), attendu, reason: numero);
    }
  });

  test('l’espacement se fait pendant la saisie', () {
    var champ = TextEditingValue.empty;
    void taper(String texte, TextInputFormatter format) {
      for (final c in texte.split('')) {
        final fin = champ.text + c;
        champ = format.formatEditUpdate(
          champ,
          TextEditingValue(
            text: fin,
            selection: TextSelection.collapsed(offset: fin.length),
          ),
        );
      }
    }

    taper('76000001', FormatNumero());
    expect(visible(champ.text), '76 00 00 01');
    expect(champ.selection.end, champ.text.length);

    // Un chiffre corrigé au milieu : le curseur reste à sa place.
    champ = FormatNumero().formatEditUpdate(
      champ,
      const TextEditingValue(
        text: '765\u00a000\u00a000\u00a001',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    expect(visible(champ.text), '76 50 00 00 1');
    expect(champ.text.substring(0, champ.selection.end), endsWith('5'));

    champ = TextEditingValue.empty;
    taper('+226 76 00 00 01', FormatNumero());
    expect(visible(champ.text), '+226 76 00 00 01');
    expect(normaliserNumero(champ.text), '76000001');

    champ = TextEditingValue.empty;
    taper('125000', FormatMontant());
    expect(visible(champ.text), '125 000');
  });
}
