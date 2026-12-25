import 'package:path/path.dart' as chemins;
import 'package:sqflite/sqflite.dart';

import '../famille/modeles.dart';
import 'stockage.dart';

class StockageSqlite implements Stockage {
  StockageSqlite(this._base);

  final Database _base;

  static Future<StockageSqlite> ouvrir({
    DatabaseFactory? fabrique,
    String? chemin,
  }) async {
    final f = fabrique ?? databaseFactory;
    final base = await f.openDatabase(
      chemin ?? chemins.join(await f.getDatabasesPath(), 'cotifam.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _creer,
      ),
    );
    return StockageSqlite(base);
  }

  static Future<void> _creer(Database db, int version) async {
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

  Future<void> fermer() => _base.close();

  @override
  Future<Famille?> charger() async {
    final familles = await _base.query('famille', limit: 1);
    if (familles.isEmpty) return null;
    final f = familles.first;
    final id = f['id']! as String;
    final paliers = await _base.query(
      'palier',
      where: 'famille_id = ?',
      whereArgs: [id],
      orderBy: 'code',
    );
    final membres = await _base.query(
      'membre',
      where: 'famille_id = ?',
      whereArgs: [id],
      orderBy: 'rowid',
    );
    final numeros = await _base.query('numero', orderBy: 'rang');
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
      for (final MapEntry(key: code, value: montant)
          in famille.paliers.entries) {
        await t.insert('palier', {
          'famille_id': famille.id,
          'code': code,
          'montant': montant,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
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
}
