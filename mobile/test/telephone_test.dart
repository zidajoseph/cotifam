import 'package:cotifam/famille/telephone.dart';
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

  test('l’affichage espace les numéros burkinabè', () {
    expect(afficherNumero('76000001'), '76\u00a000\u00a000\u00a001');
    expect(afficherNumero('+33600000008'), '+33600000008');
  });
}
