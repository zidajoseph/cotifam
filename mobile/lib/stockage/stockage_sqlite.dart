import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as chemins;
import 'package:sqflite/sqflite.dart';

import '../famille/modeles.dart';
import 'stockage.dart';

class StockageSqlite implements Stockage {
  StockageSqlite._(this._fabrique, this._chemin, this._base);

  final DatabaseFactory _fabrique;
  final String _chemin;
  Database _base;

  /// Une fonction par version de la base, dans l'ordre. Une version livrée ne
  /// se modifie plus : tout changement s'ajoute à la fin.
  static final _migrations = [_version1, _version2];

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
    for (final action in ['UPDATE', 'DELETE']) {
      lot.execute('''
        CREATE TRIGGER historique_${action.toLowerCase()}
        BEFORE $action ON historique
        BEGIN SELECT RAISE(ABORT, 'historique non modifiable'); END''');
    }
    await lot.commit(noResult: true);
  }

  static Future<void> _version2(Database db) => db.execute('''
    CREATE TABLE sauvegarde (
      famille_id TEXT PRIMARY KEY REFERENCES famille(id),
      quand TEXT NOT NULL,
      historique_numero INTEGER NOT NULL
    )''');

  Future<void> fermer() => _base.close();

  @override
  Future<Famille?> charger() => _lireFamille(_base);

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
  Future<void> enregistrer(Famille famille, List<Entree> entrees) {
    return _base.transaction((t) async {
      await t.rawInsert(
        '''
        INSERT INTO famille (id, nom, moi) VALUES (?, ?, ?)
        ON CONFLICT (id) DO UPDATE SET nom = excluded.nom, moi = excluded.moi
        ''',
        [famille.id, famille.nom, famille.moi],
      );
      await t.delete(
        'palier',
        where: 'famille_id = ?',
        whereArgs: [famille.id],
      );
      for (final MapEntry(key: code, value: montant)
          in famille.paliers.entries) {
        await t.insert('palier', {
          'famille_id': famille.id,
          'code': code,
          'montant': montant,
        });
      }
      for (final m in famille.membres) {
        await t.rawInsert(
          '''
          INSERT INTO membre
            (id, famille_id, nom, palier, admin, tresorier, parti_le)
          VALUES (?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT (id) DO UPDATE SET
            nom = excluded.nom, palier = excluded.palier,
            admin = excluded.admin, tresorier = excluded.tresorier,
            parti_le = excluded.parti_le
          ''',
          [
            m.id,
            famille.id,
            m.nom,
            m.palier,
            m.admin ? 1 : 0,
            m.tresorier ? 1 : 0,
            m.partiLe?.toUtc().toIso8601String(),
          ],
        );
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
      for (final e in entrees) {
        await t.insert('historique', {
          'famille_id': famille.id,
          'quand': e.quand.toUtc().toIso8601String(),
          'auteur': e.auteur,
          'texte': e.texte,
        });
      }
    });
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
        where: "type = 'trigger' AND tbl_name = 'historique'",
      );
      final famille = await _lireFamille(base);
      if (famille == null ||
          protections.length != 2 ||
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
