import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as chemins;
import 'package:sqflite/sqflite.dart';

import '../cagnottes/modeles.dart';
import '../caisse/modeles.dart';
import '../codes/modeles.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import 'donnees.dart';
import 'stockage.dart';

class StockageSqlite implements Stockage {
  StockageSqlite._(this._fabrique, this._chemin, this._base);

  final DatabaseFactory _fabrique;
  final String _chemin;
  Database _base;

  /// Une fonction par version de la base, dans l'ordre. Une version livrée ne
  /// se modifie plus : tout changement s'ajoute à la fin.
  static final _migrations = [
    _version1,
    _version2,
    _version3,
    _version4,
    _version5,
    _version6,
  ];

  static const _tablesProtegees = [
    'historique',
    'photo',
    'operation',
    'correction',
  ];

  static Future<StockageSqlite> ouvrir({
    DatabaseFactory? fabrique,
    String? chemin,
  }) async {
    final f = fabrique ?? databaseFactory;
    final c = chemin ?? chemins.join(await f.getDatabasesPath(), 'cotifam.db');
    return StockageSqlite._(f, c, await _ouvrirBase(f, c));
  }

  static Future<Database> _ouvrirBase(DatabaseFactory f, String chemin) =>
      f.openDatabase(
        chemin,
        options: OpenDatabaseOptions(
          version: _migrations.length,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) => _migrer(db, 0, version),
          onUpgrade: _migrer,
          onDowngrade: (_, _, _) => throw const SauvegardeTropRecente(),
        ),
      );

  static Future<void> _migrer(Database db, int avant, int apres) async {
    for (final migration in _migrations.sublist(avant, apres)) {
      await migration(db);
    }
  }

  static Future<void> _version1(Database db) async {
    final lot = db.batch()
      ..execute('''
        CREATE TABLE famille (
          id TEXT PRIMARY KEY,
          nom TEXT NOT NULL,
          moi TEXT NOT NULL
        )''')
      ..execute('''
        CREATE TABLE palier (
          famille_id TEXT NOT NULL REFERENCES famille(id),
          code TEXT NOT NULL,
          montant INTEGER NOT NULL CHECK (montant >= 0),
          PRIMARY KEY (famille_id, code)
        )''')
      ..execute('''
        CREATE TABLE membre (
          id TEXT PRIMARY KEY,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          nom TEXT NOT NULL,
          palier TEXT NOT NULL,
          admin INTEGER NOT NULL,
          tresorier INTEGER NOT NULL,
          parti_le TEXT
        )''')
      ..execute('''
        CREATE TABLE numero (
          membre_id TEXT NOT NULL REFERENCES membre(id),
          rang INTEGER NOT NULL,
          valeur TEXT NOT NULL,
          service TEXT,
          PRIMARY KEY (membre_id, valeur)
        )''')
      ..execute('''
        CREATE TABLE historique (
          numero INTEGER PRIMARY KEY AUTOINCREMENT,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          quand TEXT NOT NULL,
          auteur TEXT NOT NULL,
          texte TEXT NOT NULL
        )''');
    // L'historique est protégé par la base elle-même.
    _proteger(lot, 'historique');
    await lot.commit(noResult: true);
  }

  static Future<void> _version2(Database db) => db.execute('''
    CREATE TABLE sauvegarde (
      famille_id TEXT PRIMARY KEY REFERENCES famille(id),
      quand TEXT NOT NULL,
      historique_numero INTEGER NOT NULL
    )''');

  /// Cotisations, caisse et photos.
  static Future<void> _version3(Database db) async {
    final lot = db.batch();
    for (final colonne in [
      "famille ADD COLUMN premier_mois TEXT NOT NULL DEFAULT ''",
      'famille ADD COLUMN rythme INTEGER NOT NULL DEFAULT 1',
      'famille ADD COLUMN jour_echeance INTEGER',
      'membre ADD COLUMN cotise_depuis TEXT',
      'membre ADD COLUMN report INTEGER NOT NULL DEFAULT 0',
      'membre ADD COLUMN dispense_jusqua TEXT',
      'membre ADD COLUMN dispense_motif TEXT',
    ]) {
      lot.execute('ALTER TABLE $colonne');
    }
    lot
      ..execute("UPDATE famille SET premier_mois = strftime('%Y-%m-01', 'now')")
      ..execute('''
        CREATE TABLE periode (
          famille_id TEXT NOT NULL REFERENCES famille(id),
          debut TEXT NOT NULL,
          mois INTEGER NOT NULL,
          limite TEXT NOT NULL,
          PRIMARY KEY (famille_id, debut)
        )''')
      ..execute('''
        CREATE TABLE echeance (
          famille_id TEXT NOT NULL,
          membre_id TEXT NOT NULL REFERENCES membre(id),
          debut TEXT NOT NULL,
          montant INTEGER NOT NULL CHECK (montant >= 0),
          dispense TEXT,
          PRIMARY KEY (membre_id, debut),
          FOREIGN KEY (famille_id, debut) REFERENCES periode(famille_id, debut)
        )''')
      ..execute('''
        CREATE TABLE photo (
          id TEXT PRIMARY KEY,
          octets BLOB NOT NULL
        )''')
      ..execute('''
        CREATE TABLE operation (
          rang INTEGER PRIMARY KEY AUTOINCREMENT,
          id TEXT NOT NULL UNIQUE,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          type TEXT NOT NULL,
          montant INTEGER NOT NULL CHECK (montant <> 0),
          date TEXT NOT NULL,
          numero TEXT,
          membre_id TEXT REFERENCES membre(id),
          cagnotte_id TEXT,
          tiers TEXT,
          motif TEXT,
          reference TEXT,
          origine TEXT,
          photo_id TEXT REFERENCES photo(id),
          lien TEXT,
          auteur TEXT NOT NULL,
          cree_le TEXT NOT NULL
        )''')
      ..execute('''
        CREATE TABLE correction (
          operation_id TEXT PRIMARY KEY REFERENCES operation(id),
          remplacee_par TEXT REFERENCES operation(id),
          motif TEXT NOT NULL,
          auteur TEXT NOT NULL,
          quand TEXT NOT NULL
        )''');
    for (final table in ['photo', 'operation', 'correction']) {
      _proteger(lot, table);
    }
    await lot.commit(noResult: true);
  }

  static Future<void> _version4(Database db) async {
    final lot = db.batch()
      ..execute('''
        CREATE TABLE evenement (
          id TEXT PRIMARY KEY,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          nom TEXT NOT NULL,
          masque INTEGER NOT NULL
        )''')
      ..execute('''
        CREATE TABLE cagnotte (
          id TEXT PRIMARY KEY,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          titre TEXT NOT NULL,
          evenement_id TEXT NOT NULL,
          membre_id TEXT REFERENCES membre(id),
          personne TEXT,
          objectif INTEGER,
          limite TEXT,
          participation TEXT NOT NULL,
          montants TEXT NOT NULL,
          cree_le TEXT NOT NULL,
          close_le TEXT
        )''')
      ..execute('''
        CREATE TABLE participant (
          cagnotte_id TEXT NOT NULL REFERENCES cagnotte(id),
          membre_id TEXT NOT NULL REFERENCES membre(id),
          attendu INTEGER,
          PRIMARY KEY (cagnotte_id, membre_id)
        )''');
    await lot.commit(noResult: true);
  }

  static Future<void> _version5(Database db) => db.execute('''
    CREATE TABLE reglage (
      cle TEXT PRIMARY KEY,
      valeur TEXT NOT NULL
    )''');

  static Future<void> _version6(Database db) => db.execute('''
    CREATE TABLE utilisateur (
      membre_id TEXT PRIMARY KEY REFERENCES membre (id),
      empreinte TEXT NOT NULL,
      essais INTEGER NOT NULL,
      attente TEXT
    )''');

  /// Interdit de modifier ou d'effacer les lignes d'une table.
  static void _proteger(Batch lot, String table) {
    for (final action in ['UPDATE', 'DELETE']) {
      lot.execute('''
        CREATE TRIGGER ${table}_${action.toLowerCase()}
        BEFORE $action ON $table
        BEGIN SELECT RAISE(ABORT, '$table non modifiable'); END''');
    }
  }

  Future<void> fermer() => _base.close();

  @override
  Future<Donnees?> charger() async {
    final famille = await _lireFamille(_base);
    if (famille == null) return null;
    final operations = await _base.query('operation', orderBy: 'rang');
    final corrections = await _base.query('correction');
    final cagnottes = await _lireCagnottes(_base);
    final evenements = await _lireEvenements(_base);
    final reglages = await _base.query('reglage');
    final utilisateurs = await _base.query('utilisateur');
    return Donnees(
      famille: famille,
      cagnottes: cagnottes,
      evenements: evenements,
      reglages: {
        for (final r in reglages) r['cle']! as String: r['valeur']! as String,
      },
      utilisateurs: {
        for (final u in utilisateurs)
          u['membre_id']! as String: Utilisateur(
            membreId: u['membre_id']! as String,
            empreinte: u['empreinte']! as String,
            essais: u['essais']! as int,
            attente: switch (u['attente']) {
              final String date => DateTime.parse(date),
              _ => null,
            },
          ),
      },
      periodes: [
        for (final p in await _base.query('periode', orderBy: 'debut'))
          Periode(
            debut: lireJour(p['debut']! as String),
            mois: p['mois']! as int,
            limite: lireJour(p['limite']! as String),
          ),
      ],
      echeances: [
        for (final e in await _base.query('echeance', orderBy: 'debut'))
          Echeance(
            membreId: e['membre_id']! as String,
            debut: lireJour(e['debut']! as String),
            montant: e['montant']! as int,
            dispense: e['dispense'] as String?,
          ),
      ],
      operations: [
        for (final o in operations)
          Operation(
            id: o['id']! as String,
            type: TypeOperation.values.byName(o['type']! as String),
            montant: o['montant']! as int,
            date: lireJour(o['date']! as String),
            numero: o['numero'] as String?,
            membreId: o['membre_id'] as String?,
            cagnotteId: o['cagnotte_id'] as String?,
            tiers: o['tiers'] as String?,
            motif: o['motif'] as String?,
            reference: o['reference'] as String?,
            origine: o['origine'] as String?,
            photoId: o['photo_id'] as String?,
            lien: o['lien'] as String?,
            auteur: o['auteur']! as String,
            creeLe: DateTime.parse(o['cree_le']! as String),
          ),
      ],
      corrections: {
        for (final c in corrections)
          c['operation_id']! as String: Correction(
            operationId: c['operation_id']! as String,
            remplaceePar: c['remplacee_par'] as String?,
            motif: c['motif']! as String,
            auteur: c['auteur']! as String,
            quand: DateTime.parse(c['quand']! as String),
          ),
      },
    );
  }

  /// Événements prédéfinis, avec les changements et les ajouts de la famille.
  static Future<List<Evenement>> _lireEvenements(Database base) async {
    final propres = {
      for (final e in await base.query('evenement', orderBy: 'rowid'))
        e['id']! as String: Evenement(
          id: e['id']! as String,
          nom: e['nom']! as String,
          masque: e['masque'] == 1,
        ),
    };
    return [
      for (final e in evenementsPredefinis) propres.remove(e.id) ?? e,
      ...propres.values,
    ];
  }

  static Future<List<Cagnotte>> _lireCagnottes(Database base) async {
    final participants = await base.query('participant', orderBy: 'rowid');
    return [
      for (final c in await base.query('cagnotte', orderBy: 'rowid'))
        Cagnotte(
          id: c['id']! as String,
          titre: c['titre']! as String,
          evenementId: c['evenement_id']! as String,
          membreId: c['membre_id'] as String?,
          personne: c['personne'] as String?,
          objectif: c['objectif'] as int?,
          limite: _jourOuNul(c['limite']),
          participation: Participation.values.byName(
            c['participation']! as String,
          ),
          montants: (jsonDecode(c['montants']! as String) as Map)
              .cast<String, int>(),
          creeLe: DateTime.parse(c['cree_le']! as String),
          closeLe: switch (c['close_le']) {
            final String date => DateTime.parse(date),
            _ => null,
          },
          participants: {
            for (final p in participants)
              if (p['cagnotte_id'] == c['id'])
                p['membre_id']! as String: p['attendu'] as int?,
          },
        ),
    ];
  }

  static DateTime? _jourOuNul(Object? valeur) =>
      valeur == null ? null : lireJour(valeur as String);

  static Future<Famille?> _lireFamille(Database base) async {
    final familles = await base.query('famille', limit: 1);
    if (familles.isEmpty) return null;
    final f = familles.first;
    final id = f['id']! as String;
    final paliers = await base.query(
      'palier',
      where: 'famille_id = ?',
      whereArgs: [id],
      orderBy: 'code',
    );
    final membres = await base.query(
      'membre',
      where: 'famille_id = ?',
      whereArgs: [id],
      orderBy: 'rowid',
    );
    final numeros = await base.query('numero', orderBy: 'rang');
    return Famille(
      id: id,
      nom: f['nom']! as String,
      moi: f['moi']! as String,
      premierMois: lireJour(f['premier_mois']! as String),
      rythme: f['rythme']! as int,
      jourEcheance: f['jour_echeance'] as int?,
      paliers: {
        for (final p in paliers) p['code']! as String: p['montant']! as int,
      },
      membres: [
        for (final m in membres)
          Membre(
            id: m['id']! as String,
            nom: m['nom']! as String,
            palier: m['palier']! as String,
            admin: m['admin'] == 1,
            tresorier: m['tresorier'] == 1,
            partiLe: switch (m['parti_le']) {
              final String date => DateTime.parse(date),
              _ => null,
            },
            cotiseDepuis: _jourOuNul(m['cotise_depuis']),
            report: m['report']! as int,
            dispenseJusqua: _jourOuNul(m['dispense_jusqua']),
            dispenseMotif: m['dispense_motif'] as String?,
            numeros: [
              for (final n in numeros)
                if (n['membre_id'] == m['id'])
                  Numero(
                    n['valeur']! as String,
                    service: n['service'] as String?,
                  ),
            ],
          ),
      ],
    );
  }

  @override
  Future<void> enregistrer(Changement changement, List<Entree> entrees) {
    return _base.transaction((t) async {
      final famille = changement.famille;
      await _enregistrerFamille(t, famille);
      final dansFamille = {'famille_id': famille.id};
      if (changement.refairePeriodes) {
        for (final table in ['echeance', 'periode']) {
          await t.delete(
            table,
            where: 'famille_id = ?',
            whereArgs: [famille.id],
          );
        }
      }
      for (final p in changement.periodes) {
        await t.insert('periode', {
          ...dansFamille,
          'debut': ecrireJour(p.debut),
          'mois': p.mois,
          'limite': ecrireJour(p.limite),
        });
      }
      for (final e in changement.echeances) {
        await t.insert('echeance', {
          ...dansFamille,
          'membre_id': e.membreId,
          'debut': ecrireJour(e.debut),
          'montant': e.montant,
          'dispense': e.dispense,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final MapEntry(key: cle, value: valeur)
          in changement.reglages.entries) {
        await t.delete('reglage', where: 'cle = ?', whereArgs: [cle]);
        if (valeur != null) {
          await t.insert('reglage', {'cle': cle, 'valeur': valeur});
        }
      }
      for (final id in changement.sansCode) {
        await _retirerCode(t, id);
      }
      for (final u in changement.utilisateurs) {
        await t.insert('utilisateur', {
          'membre_id': u.membreId,
          'empreinte': u.empreinte,
          'essais': u.essais,
          'attente': u.attente?.toUtc().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final e in changement.evenements) {
        await _ecraser(t, 'evenement', {
          ...dansFamille,
          'id': e.id,
          'nom': e.nom,
          'masque': e.masque ? 1 : 0,
        });
      }
      for (final c in changement.cagnottes) {
        await _ecraser(t, 'cagnotte', {
          ...dansFamille,
          'id': c.id,
          'titre': c.titre,
          'evenement_id': c.evenementId,
          'membre_id': c.membreId,
          'personne': c.personne,
          'objectif': c.objectif,
          'limite': _ecrireOuNul(c.limite),
          'participation': c.participation.name,
          'montants': jsonEncode(c.montants),
          'cree_le': c.creeLe.toUtc().toIso8601String(),
          'close_le': c.closeLe?.toUtc().toIso8601String(),
        });
        await t.delete(
          'participant',
          where: 'cagnotte_id = ?',
          whereArgs: [c.id],
        );
        for (final MapEntry(key: id, value: attendu)
            in c.participants.entries) {
          await t.insert('participant', {
            'cagnotte_id': c.id,
            'membre_id': id,
            'attendu': attendu,
          });
        }
      }
      for (final p in changement.photos) {
        await t.insert('photo', {'id': p.id, 'octets': p.octets});
      }
      for (final o in changement.operations) {
        await t.insert('operation', {
          ...dansFamille,
          'id': o.id,
          'type': o.type.name,
          'montant': o.montant,
          'date': ecrireJour(o.date),
          'numero': o.numero,
          'membre_id': o.membreId,
          'cagnotte_id': o.cagnotteId,
          'tiers': o.tiers,
          'motif': o.motif,
          'reference': o.reference,
          'origine': o.origine,
          'photo_id': o.photoId,
          'lien': o.lien,
          'auteur': o.auteur,
          'cree_le': o.creeLe.toUtc().toIso8601String(),
        });
      }
      for (final c in changement.corrections) {
        await t.insert('correction', {
          'operation_id': c.operationId,
          'remplacee_par': c.remplaceePar,
          'motif': c.motif,
          'auteur': c.auteur,
          'quand': c.quand.toUtc().toIso8601String(),
        });
      }
      for (final e in entrees) {
        await t.insert('historique', {
          ...dansFamille,
          'quand': e.quand.toUtc().toIso8601String(),
          'auteur': e.auteur,
          'texte': e.texte,
        });
      }
    });
  }

  static Future<void> _retirerCode(Transaction t, String membreId) =>
      t.delete('utilisateur', where: 'membre_id = ?', whereArgs: [membreId]);

  static Future<void> _ecraser(
    Transaction t,
    String table,
    Map<String, Object?> ligne,
  ) async {
    // Ni REPLACE, qui effacerait la ligne et casserait les liens, ni
    // ON CONFLICT DO UPDATE, absent du SQLite d'Android 10 et avant.
    final modifiees = await t.update(
      table,
      ligne,
      where: 'id = ?',
      whereArgs: [ligne['id']],
    );
    if (modifiees == 0) await t.insert(table, ligne);
  }

  static Future<void> _enregistrerFamille(
    Transaction t,
    Famille famille,
  ) async {
    await _ecraser(t, 'famille', {
      'id': famille.id,
      'nom': famille.nom,
      'moi': famille.moi,
      'premier_mois': ecrireJour(famille.premierMois),
      'rythme': famille.rythme,
      'jour_echeance': famille.jourEcheance,
    });
    await t.delete('palier', where: 'famille_id = ?', whereArgs: [famille.id]);
    for (final MapEntry(key: code, value: montant) in famille.paliers.entries) {
      await t.insert('palier', {
        'famille_id': famille.id,
        'code': code,
        'montant': montant,
      });
    }
    for (final m in famille.membres) {
      await _ecraser(t, 'membre', {
        'id': m.id,
        'famille_id': famille.id,
        'nom': m.nom,
        'palier': m.palier,
        'admin': m.admin ? 1 : 0,
        'tresorier': m.tresorier ? 1 : 0,
        'parti_le': m.partiLe?.toUtc().toIso8601String(),
        'cotise_depuis': _ecrireOuNul(m.cotiseDepuis),
        'report': m.report,
        'dispense_jusqua': _ecrireOuNul(m.dispenseJusqua),
        'dispense_motif': m.dispenseMotif,
      });
      if (!m.actif) await _retirerCode(t, m.id);
      await t.delete('numero', where: 'membre_id = ?', whereArgs: [m.id]);
      for (final (rang, n) in m.numeros.indexed) {
        await t.insert('numero', {
          'membre_id': m.id,
          'rang': rang,
          'valeur': n.valeur,
          'service': n.service,
        });
      }
    }
  }

  static String? _ecrireOuNul(DateTime? jour) =>
      jour == null ? null : ecrireJour(jour);

  @override
  Future<Uint8List?> lirePhoto(String id) async {
    // Android limite la taille d'une ligne lue : la photo arrive par morceaux.
    const morceau = 500000;
    final octets = BytesBuilder(copy: false);
    while (true) {
      final lignes = await _base.rawQuery(
        'SELECT substr(octets, ?, ?) AS part FROM photo WHERE id = ?',
        [octets.length + 1, morceau, id],
      );
      if (lignes.isEmpty) return null;
      final part = lignes.first['part'] as Uint8List?;
      if (part != null) octets.add(part);
      if (part == null || part.length < morceau) return octets.takeBytes();
    }
  }

  @override
  Future<List<Entree>> historique(String familleId) async {
    final lignes = await _base.query(
      'historique',
      where: 'famille_id = ?',
      whereArgs: [familleId],
      orderBy: 'numero DESC',
    );
    return [
      for (final l in lignes)
        Entree(
          quand: DateTime.parse(l['quand']! as String),
          auteur: l['auteur']! as String,
          texte: l['texte']! as String,
        ),
    ];
  }

  @override
  Future<Uint8List> exporter() async {
    // Base fermée, tout son contenu est dans un seul fichier.
    await _base.close();
    try {
      return await File(_chemin).readAsBytes();
    } finally {
      _base = await _ouvrirBase(_fabrique, _chemin);
    }
  }

  String get _cheminRecu => '$_chemin.recu';

  @override
  Future<Famille> examiner(Uint8List copie) async {
    try {
      return await _preparer(copie);
    } finally {
      await _fabrique.deleteDatabase(_cheminRecu);
    }
  }

  /// Écrit la copie à côté de la base, la vérifie et la met à niveau.
  Future<Famille> _preparer(Uint8List copie) async {
    await _fabrique.deleteDatabase(_cheminRecu);
    await File(_cheminRecu).writeAsBytes(copie, flush: true);
    Database? base;
    try {
      base = await _fabrique.openDatabase(
        _cheminRecu,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      final version = await base.getVersion();
      if (version > _migrations.length) throw const SauvegardeTropRecente();
      final controle = await base.rawQuery('PRAGMA integrity_check');
      final liens = await base.rawQuery('PRAGMA foreign_key_check');
      if (version < 1 ||
          controle.first.values.first != 'ok' ||
          liens.isNotEmpty) {
        throw const SauvegardeIllisible();
      }
      await base.close();
      base = await _ouvrirBase(_fabrique, _cheminRecu);
      final protections = await base.query(
        'sqlite_master',
        where: "type = 'trigger'",
      );
      final famille = await _lireFamille(base);
      if (famille == null ||
          protections.length != 2 * _tablesProtegees.length ||
          !famille.membres.any((m) => m.id == famille.moi)) {
        throw const SauvegardeIllisible();
      }
      return famille;
    } on SauvegardeTropRecente {
      rethrow;
    } catch (_) {
      throw const SauvegardeIllisible();
    } finally {
      await base?.close();
    }
  }

  @override
  Future<void> remplacer(Uint8List copie) async {
    final ancienne = '$_chemin.avant';
    try {
      await _preparer(copie);
      await _base.close();
      var remplacee = false;
      try {
        await File(_chemin).copy(ancienne);
        // Le changement de nom se fait d'un coup : même si le téléphone
        // s'éteint, il reste toujours une base complète.
        await File(_cheminRecu).rename(_chemin);
        remplacee = true;
        _base = await _ouvrirBase(_fabrique, _chemin);
      } catch (_) {
        if (remplacee) await File(ancienne).rename(_chemin);
        _base = await _ouvrirBase(_fabrique, _chemin);
        rethrow;
      }
    } finally {
      await _fabrique.deleteDatabase(_cheminRecu);
      await _fabrique.deleteDatabase(ancienne);
    }
  }

  @override
  Future<EtatSauvegarde> etatSauvegarde() async {
    final lignes = await _base.rawQuery('''
      SELECT s.quand, EXISTS (
        SELECT 1 FROM historique h
        WHERE h.famille_id = s.famille_id AND h.numero > s.historique_numero
      ) AS change
      FROM sauvegarde s''');
    if (lignes.isEmpty) return (derniere: null, change: true);
    return (
      derniere: DateTime.parse(lignes.first['quand']! as String),
      change: lignes.first['change'] == 1,
    );
  }

  @override
  Future<void> noterSauvegarde(DateTime quand) => _base.rawInsert(
    '''
    INSERT OR REPLACE INTO sauvegarde (famille_id, quand, historique_numero)
    SELECT f.id, ?, COALESCE(MAX(h.numero), 0)
    FROM famille f LEFT JOIN historique h ON h.famille_id = f.id
    GROUP BY f.id''',
    [quand.toUtc().toIso8601String()],
  );
}
