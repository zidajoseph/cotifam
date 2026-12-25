import 'package:cotifam/cotisations/lecture_sms.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tous ces SMS sont inventés. Les vrais formats restent à collecter.
void main() {
  test('les formes courantes sont lues', () {
    for (final (sms, montant, numero, nom, jour, reference) in [
      (
        'Vous avez recu 10000 FCFA de BOUKARY SAWADOGO, numero 70000004, le '
            '25/12/2026 a 09:42. Reference: EX251226.0942.A00417. Nouveau '
            'solde: 84250 FCFA.',
        10000,
        '70000004',
        'BOUKARY SAWADOGO',
        '2026-12-25',
        'EX251226.0942.A00417',
      ),
      (
        'Vous avez reçu 5 000.00 FCFA du 76000009, KABORE Rasmata. Votre '
            'solde est de 12 345.00 FCFA. Trans ID: PP261225.1015.B12345',
        5000,
        '76000009',
        'KABORE Rasmata',
        null,
        'PP261225.1015.B12345',
      ),
      (
        'Depot de 2.500 F CFA par ISSA OUEDRAOGO (+226 65 00 00 03) le '
            '02-01-27. Ref 123456789',
        2500,
        '65000003',
        'ISSA OUEDRAOGO',
        '2027-01-02',
        '123456789',
      ),
      (
        'Nouveau solde: 90000 FCFA. Montant: 15,000 XOF. ID: ABC1234567',
        15000,
        null,
        null,
        null,
        'ABC1234567',
      ),
      ('Transfert recu: 7500F', 7500, null, null, null, null),
    ]) {
      final lu = lireSms(sms)!;
      expect(lu.montant, montant, reason: sms);
      expect(lu.numero, numero, reason: sms);
      expect(lu.nom, nom, reason: sms);
      expect(lu.date?.toIso8601String().substring(0, 10), jour, reason: sms);
      expect(lu.reference, reference, reason: sms);
      expect(lu.envoi, isFalse, reason: sms);
    }
  });

  test('un nombre voisin ne se mélange pas au montant', () {
    for (final (sms, montant) in [
      ('Vous avez recu de 70000004 10000 FCFA', 10000),
      ('Vous avez recu le 05/12/2026 500 FCFA', 500),
      ('Depot le 05/12 7500 FCFA', 7500),
      ('Trans 123456 du 70 00 00 04 25 000 F', 25000),
      ('Vous avez recu 1.250.000,00 FCFA', 1250000),
      ('Vous avez recu 10,000.00 FCFA', 10000),
      ('Vous avez recu 2500.5 FCFA', 2500),
      ('Recu : 10\u00a0000\u202fFCFA', 10000),
    ]) {
      expect(lireSms(sms)?.montant, montant, reason: sms);
    }
  });

  test('un texte sans montant ne donne rien', () {
    for (final sms in [
      '',
      'Bonjour, tu passes ce soir ?',
      'Votre solde est de 5000 FCFA.',
      'Vous avez recu 0 FCFA',
    ]) {
      expect(lireSms(sms), isNull, reason: sms);
    }
  });

  test('un envoi est signalé, une date impossible est ignorée', () {
    final lu = lireSms(
      'Vous avez envoyé 3000 FCFA à AWA SAWADOGO le 31/02/2026.',
    )!;
    expect(lu.envoi, isTrue);
    expect(lu.date, isNull);
  });

  group('reconnaître le membre', () {
    Membre m(String nom, [List<String> numeros = const []]) => Membre(
      id: nom,
      nom: nom,
      palier: 'A',
      numeros: [for (final n in numeros) Numero(n)],
    );
    final membres = [
      m('Boukary Sawadogo', ['70000004']),
      m('Awa Sawadogo', ['65000001']),
      m('Salif Sawadogo', ['65000001']),
      m('Rasmata Kaboré'),
    ];
    List<String> qui({String? numero, String? nom}) => [
      for (final x in reconnaitre(
        SmsLu(montant: 1, numero: numero, nom: nom),
        membres,
      ))
        x.nom,
    ];

    test('par son numéro, même si le nom diffère', () {
      expect(qui(numero: '70000004', nom: 'AUTRE NOM'), ['Boukary Sawadogo']);
    });
    test('par son nom, sans accent et dans tout ordre', () {
      expect(qui(numero: '01000000', nom: 'KABORE RASMATA'), [
        'Rasmata Kaboré',
      ]);
    });
    test('numéro partagé : le nom départage, sinon les deux', () {
      expect(qui(numero: '65000001', nom: 'SALIF SAWADOGO'), [
        'Salif Sawadogo',
      ]);
      expect(qui(numero: '65000001'), hasLength(2));
    });
    test('inconnu', () => expect(qui(numero: '71000000'), isEmpty));
  });
}
