-- Base écrite par l'application de l'époque, version 3. Ne pas la modifier.
BEGIN TRANSACTION;
CREATE TABLE correction (
          operation_id TEXT PRIMARY KEY REFERENCES operation(id),
          remplacee_par TEXT REFERENCES operation(id),
          motif TEXT NOT NULL,
          auteur TEXT NOT NULL,
          quand TEXT NOT NULL
        );
INSERT INTO "correction" VALUES('849028b7c8eb6714d04ce2d091df50af','97c026dcf2041908e99d055d291dee71','erreur','Aminata Sawadogo','2026-12-05T09:00:00.000Z');
CREATE TABLE echeance (
          famille_id TEXT NOT NULL,
          membre_id TEXT NOT NULL REFERENCES membre(id),
          debut TEXT NOT NULL,
          montant INTEGER NOT NULL CHECK (montant >= 0),
          dispense TEXT,
          PRIMARY KEY (membre_id, debut),
          FOREIGN KEY (famille_id, debut) REFERENCES periode(famille_id, debut)
        );
INSERT INTO "echeance" VALUES('9100437ec99d5b88c37d934f5798f58c','a41d14e8bb386d3a5df49796d35c4be7','2026-12-01',10000,NULL);
INSERT INTO "echeance" VALUES('9100437ec99d5b88c37d934f5798f58c','73672b97846cacdab07f40d58e4934f3','2026-12-01',5000,NULL);
INSERT INTO "echeance" VALUES('9100437ec99d5b88c37d934f5798f58c','42d7f3d0203e84238e93feca301f5d88','2026-12-01',2000,'Études');
CREATE TABLE famille (
          id TEXT PRIMARY KEY,
          nom TEXT NOT NULL,
          moi TEXT NOT NULL
        , premier_mois TEXT NOT NULL DEFAULT '', rythme INTEGER NOT NULL DEFAULT 1, jour_echeance INTEGER);
INSERT INTO "famille" VALUES('9100437ec99d5b88c37d934f5798f58c','Sawadogo','a41d14e8bb386d3a5df49796d35c4be7','2026-12-01',1,10);
CREATE TABLE historique (
          numero INTEGER PRIMARY KEY AUTOINCREMENT,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          quand TEXT NOT NULL,
          auteur TEXT NOT NULL,
          texte TEXT NOT NULL
        );
INSERT INTO "historique" VALUES(1,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Famille Sawadogo créée');
INSERT INTO "historique" VALUES(2,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Cotisation par paliers : A 10 000 F, B 5 000 F, C 2 000 F');
INSERT INTO "historique" VALUES(3,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Tous les mois, à payer au plus tard le 10 du mois');
INSERT INTO "historique" VALUES(4,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Caisse confiée à Aminata Sawadogo');
INSERT INTO "historique" VALUES(5,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Boukary Sawadogo rejoint la famille, palier B');
INSERT INTO "historique" VALUES(6,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Boukary Sawadogo, numéro ajouté : 10 00 00 04');
INSERT INTO "historique" VALUES(7,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Issa Sawadogo rejoint la famille, palier C');
INSERT INTO "historique" VALUES(8,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Solde de départ, 50 000 F, Espèces');
INSERT INTO "historique" VALUES(9,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Cotisation, Boukary Sawadogo, 4 000 F, Espèces');
INSERT INTO "historique" VALUES(10,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Corrigé : Cotisation, Boukary Sawadogo, 4 000 F, Espèces devient Cotisation, Boukary Sawadogo, 5 000 F, Espèces. Motif : erreur');
INSERT INTO "historique" VALUES(11,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Dépense, Chaises, 10 000 F, Espèces');
INSERT INTO "historique" VALUES(12,'9100437ec99d5b88c37d934f5798f58c','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Issa Sawadogo est dispensé jusqu’à fin février 2027 : Études');
CREATE TABLE membre (
          id TEXT PRIMARY KEY,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          nom TEXT NOT NULL,
          palier TEXT NOT NULL,
          admin INTEGER NOT NULL,
          tresorier INTEGER NOT NULL,
          parti_le TEXT
        , cotise_depuis TEXT, report INTEGER NOT NULL DEFAULT 0, dispense_jusqua TEXT, dispense_motif TEXT);
INSERT INTO "membre" VALUES('a41d14e8bb386d3a5df49796d35c4be7','9100437ec99d5b88c37d934f5798f58c','Aminata Sawadogo','A',1,1,NULL,NULL,0,NULL,NULL);
INSERT INTO "membre" VALUES('73672b97846cacdab07f40d58e4934f3','9100437ec99d5b88c37d934f5798f58c','Boukary Sawadogo','B',0,0,NULL,NULL,0,NULL,NULL);
INSERT INTO "membre" VALUES('42d7f3d0203e84238e93feca301f5d88','9100437ec99d5b88c37d934f5798f58c','Issa Sawadogo','C',0,0,NULL,NULL,0,'2027-03-01','Études');
CREATE TABLE numero (
          membre_id TEXT NOT NULL REFERENCES membre(id),
          rang INTEGER NOT NULL,
          valeur TEXT NOT NULL,
          service TEXT,
          PRIMARY KEY (membre_id, valeur)
        );
INSERT INTO "numero" VALUES('73672b97846cacdab07f40d58e4934f3',0,'10000004',NULL);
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
        );
INSERT INTO "operation" VALUES(1,'6cf11fc15a2e45edba802ca978603d56','9100437ec99d5b88c37d934f5798f58c','soldeDepart',50000,'2026-12-05',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(2,'849028b7c8eb6714d04ce2d091df50af','9100437ec99d5b88c37d934f5798f58c','cotisation',4000,'2026-12-05',NULL,'73672b97846cacdab07f40d58e4934f3',NULL,NULL,NULL,'REF123',NULL,NULL,NULL,'Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(3,'97c026dcf2041908e99d055d291dee71','9100437ec99d5b88c37d934f5798f58c','cotisation',5000,'2026-12-05',NULL,'73672b97846cacdab07f40d58e4934f3',NULL,NULL,NULL,'REF124',NULL,NULL,NULL,'Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(4,'68f307b5c14e81a23bed01beca0136df','9100437ec99d5b88c37d934f5798f58c','depense',-10000,'2026-12-05',NULL,NULL,NULL,NULL,'Chaises',NULL,NULL,'8458f4cd2028e3f63d83b59bc58cab5d','54c3324e287b23a5d24650deb448dc4d','Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(5,'6c461e51443c8572f1b89119b5d7dd37','9100437ec99d5b88c37d934f5798f58c','frais',-200,'2026-12-05',NULL,NULL,NULL,NULL,'Frais, Chaises',NULL,NULL,NULL,'54c3324e287b23a5d24650deb448dc4d','Aminata Sawadogo','2026-12-05T09:00:00.000Z');
CREATE TABLE palier (
          famille_id TEXT NOT NULL REFERENCES famille(id),
          code TEXT NOT NULL,
          montant INTEGER NOT NULL CHECK (montant >= 0),
          PRIMARY KEY (famille_id, code)
        );
INSERT INTO "palier" VALUES('9100437ec99d5b88c37d934f5798f58c','A',10000);
INSERT INTO "palier" VALUES('9100437ec99d5b88c37d934f5798f58c','B',5000);
INSERT INTO "palier" VALUES('9100437ec99d5b88c37d934f5798f58c','C',2000);
CREATE TABLE periode (
          famille_id TEXT NOT NULL REFERENCES famille(id),
          debut TEXT NOT NULL,
          mois INTEGER NOT NULL,
          limite TEXT NOT NULL,
          PRIMARY KEY (famille_id, debut)
        );
INSERT INTO "periode" VALUES('9100437ec99d5b88c37d934f5798f58c','2026-12-01',1,'2026-12-10');
CREATE TABLE photo (
          id TEXT PRIMARY KEY,
          octets BLOB NOT NULL
        );
INSERT INTO "photo" VALUES('8458f4cd2028e3f63d83b59bc58cab5d',X'010203');
CREATE TABLE sauvegarde (
      famille_id TEXT PRIMARY KEY REFERENCES famille(id),
      quand TEXT NOT NULL,
      historique_numero INTEGER NOT NULL
    );
CREATE TRIGGER historique_update
        BEFORE UPDATE ON historique
        BEGIN SELECT RAISE(ABORT, 'historique non modifiable'); END;
CREATE TRIGGER historique_delete
        BEFORE DELETE ON historique
        BEGIN SELECT RAISE(ABORT, 'historique non modifiable'); END;
CREATE TRIGGER photo_update
        BEFORE UPDATE ON photo
        BEGIN SELECT RAISE(ABORT, 'photo non modifiable'); END;
CREATE TRIGGER photo_delete
        BEFORE DELETE ON photo
        BEGIN SELECT RAISE(ABORT, 'photo non modifiable'); END;
CREATE TRIGGER operation_update
        BEFORE UPDATE ON operation
        BEGIN SELECT RAISE(ABORT, 'operation non modifiable'); END;
CREATE TRIGGER operation_delete
        BEFORE DELETE ON operation
        BEGIN SELECT RAISE(ABORT, 'operation non modifiable'); END;
CREATE TRIGGER correction_update
        BEFORE UPDATE ON correction
        BEGIN SELECT RAISE(ABORT, 'correction non modifiable'); END;
CREATE TRIGGER correction_delete
        BEFORE DELETE ON correction
        BEGIN SELECT RAISE(ABORT, 'correction non modifiable'); END;
DELETE FROM "sqlite_sequence";
INSERT INTO "sqlite_sequence" VALUES('historique',12);
INSERT INTO "sqlite_sequence" VALUES('operation',5);
COMMIT;
PRAGMA user_version = 3;
