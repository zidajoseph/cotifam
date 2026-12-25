-- Base écrite par l'application de l'époque, version 4. Ne pas la modifier.
BEGIN TRANSACTION;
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
        );
INSERT INTO "cagnotte" VALUES('4fa278f9dccc1e345ed1794702dd4549','79bed6b9ae88758f766fd3e703501b5b','Mariage','mariage',NULL,NULL,20000,NULL,'fixe','{"A":2000}','2026-12-05T09:00:00.000Z',NULL);
CREATE TABLE correction (
          operation_id TEXT PRIMARY KEY REFERENCES operation(id),
          remplacee_par TEXT REFERENCES operation(id),
          motif TEXT NOT NULL,
          auteur TEXT NOT NULL,
          quand TEXT NOT NULL
        );
INSERT INTO "correction" VALUES('b7ff1726ab86bd468cb73ec74f042c07','522210804306e633e80f6bd2bc73a30c','erreur','Aminata Sawadogo','2026-12-05T09:00:00.000Z');
CREATE TABLE echeance (
          famille_id TEXT NOT NULL,
          membre_id TEXT NOT NULL REFERENCES membre(id),
          debut TEXT NOT NULL,
          montant INTEGER NOT NULL CHECK (montant >= 0),
          dispense TEXT,
          PRIMARY KEY (membre_id, debut),
          FOREIGN KEY (famille_id, debut) REFERENCES periode(famille_id, debut)
        );
INSERT INTO "echeance" VALUES('79bed6b9ae88758f766fd3e703501b5b','b1abcec260ff5b059cea0716ceb578b6','2026-12-01',10000,NULL);
INSERT INTO "echeance" VALUES('79bed6b9ae88758f766fd3e703501b5b','6067eab709eaad7f5c17e0626716f345','2026-12-01',5000,NULL);
INSERT INTO "echeance" VALUES('79bed6b9ae88758f766fd3e703501b5b','703c88a73b49c98303d792bf53265198','2026-12-01',2000,'Études');
CREATE TABLE evenement (
          id TEXT PRIMARY KEY,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          nom TEXT NOT NULL,
          masque INTEGER NOT NULL
        );
INSERT INTO "evenement" VALUES('deces','79bed6b9ae88758f766fd3e703501b5b','Funérailles',0);
CREATE TABLE famille (
          id TEXT PRIMARY KEY,
          nom TEXT NOT NULL,
          moi TEXT NOT NULL
        , premier_mois TEXT NOT NULL DEFAULT '', rythme INTEGER NOT NULL DEFAULT 1, jour_echeance INTEGER);
INSERT INTO "famille" VALUES('79bed6b9ae88758f766fd3e703501b5b','Sawadogo','b1abcec260ff5b059cea0716ceb578b6','2026-12-01',1,10);
CREATE TABLE historique (
          numero INTEGER PRIMARY KEY AUTOINCREMENT,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          quand TEXT NOT NULL,
          auteur TEXT NOT NULL,
          texte TEXT NOT NULL
        );
INSERT INTO "historique" VALUES(1,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Famille Sawadogo créée');
INSERT INTO "historique" VALUES(2,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Cotisation par paliers : A 10 000 F, B 5 000 F, C 2 000 F');
INSERT INTO "historique" VALUES(3,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Tous les mois, à payer au plus tard le 10 du mois');
INSERT INTO "historique" VALUES(4,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Caisse confiée à Aminata Sawadogo');
INSERT INTO "historique" VALUES(5,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Boukary Sawadogo rejoint la famille, palier B');
INSERT INTO "historique" VALUES(6,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Boukary Sawadogo, numéro ajouté : 10 00 00 04');
INSERT INTO "historique" VALUES(7,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Issa Sawadogo rejoint la famille, palier C');
INSERT INTO "historique" VALUES(8,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Solde de départ, 50 000 F, Espèces');
INSERT INTO "historique" VALUES(9,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Cotisation, Boukary Sawadogo, 4 000 F, Espèces');
INSERT INTO "historique" VALUES(10,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Corrigé : Cotisation, Boukary Sawadogo, 4 000 F, Espèces devient Cotisation, Boukary Sawadogo, 5 000 F, Espèces. Motif : erreur');
INSERT INTO "historique" VALUES(11,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Dépense, Chaises, 10 000 F, Espèces');
INSERT INTO "historique" VALUES(12,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Issa Sawadogo est dispensé jusqu’à fin février 2027 : Études');
INSERT INTO "historique" VALUES(13,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Cagnotte « Mariage » créée, 2 000 F par personne');
INSERT INTO "historique" VALUES(14,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Participation, Tante Fanta, cagnotte « Mariage », 3 000 F, Espèces');
INSERT INTO "historique" VALUES(15,'79bed6b9ae88758f766fd3e703501b5b','2026-12-05T09:00:00.000Z','Aminata Sawadogo','Événement Décès renommé Funérailles');
CREATE TABLE membre (
          id TEXT PRIMARY KEY,
          famille_id TEXT NOT NULL REFERENCES famille(id),
          nom TEXT NOT NULL,
          palier TEXT NOT NULL,
          admin INTEGER NOT NULL,
          tresorier INTEGER NOT NULL,
          parti_le TEXT
        , cotise_depuis TEXT, report INTEGER NOT NULL DEFAULT 0, dispense_jusqua TEXT, dispense_motif TEXT);
INSERT INTO "membre" VALUES('b1abcec260ff5b059cea0716ceb578b6','79bed6b9ae88758f766fd3e703501b5b','Aminata Sawadogo','A',1,1,NULL,NULL,0,NULL,NULL);
INSERT INTO "membre" VALUES('6067eab709eaad7f5c17e0626716f345','79bed6b9ae88758f766fd3e703501b5b','Boukary Sawadogo','B',0,0,NULL,NULL,0,NULL,NULL);
INSERT INTO "membre" VALUES('703c88a73b49c98303d792bf53265198','79bed6b9ae88758f766fd3e703501b5b','Issa Sawadogo','C',0,0,NULL,NULL,0,'2027-03-01','Études');
CREATE TABLE numero (
          membre_id TEXT NOT NULL REFERENCES membre(id),
          rang INTEGER NOT NULL,
          valeur TEXT NOT NULL,
          service TEXT,
          PRIMARY KEY (membre_id, valeur)
        );
INSERT INTO "numero" VALUES('6067eab709eaad7f5c17e0626716f345',0,'10000004',NULL);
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
INSERT INTO "operation" VALUES(1,'6f1d863696ac1c666611472d7d924e8c','79bed6b9ae88758f766fd3e703501b5b','soldeDepart',50000,'2026-12-05',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(2,'b7ff1726ab86bd468cb73ec74f042c07','79bed6b9ae88758f766fd3e703501b5b','cotisation',4000,'2026-12-05',NULL,'6067eab709eaad7f5c17e0626716f345',NULL,NULL,NULL,'REF123',NULL,NULL,NULL,'Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(3,'522210804306e633e80f6bd2bc73a30c','79bed6b9ae88758f766fd3e703501b5b','cotisation',5000,'2026-12-05',NULL,'6067eab709eaad7f5c17e0626716f345',NULL,NULL,NULL,'REF124',NULL,NULL,NULL,'Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(4,'cfa3660bde5f24095d15b3fa5f5b18bd','79bed6b9ae88758f766fd3e703501b5b','depense',-10000,'2026-12-05',NULL,NULL,NULL,NULL,'Chaises',NULL,NULL,'ad686d7df71bcc2d8089366fd5e6aa1f','dedce0f9fdae33bfb43c094c4e0662f6','Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(5,'d31db06bbad471786c277367459ca838','79bed6b9ae88758f766fd3e703501b5b','frais',-200,'2026-12-05',NULL,NULL,NULL,NULL,'Frais, Chaises',NULL,NULL,NULL,'dedce0f9fdae33bfb43c094c4e0662f6','Aminata Sawadogo','2026-12-05T09:00:00.000Z');
INSERT INTO "operation" VALUES(6,'3498d9aafea64f9ef06d110b675693aa','79bed6b9ae88758f766fd3e703501b5b','contribution',3000,'2026-12-05',NULL,NULL,'4fa278f9dccc1e345ed1794702dd4549','Tante Fanta',NULL,NULL,NULL,NULL,NULL,'Aminata Sawadogo','2026-12-05T09:00:00.000Z');
CREATE TABLE palier (
          famille_id TEXT NOT NULL REFERENCES famille(id),
          code TEXT NOT NULL,
          montant INTEGER NOT NULL CHECK (montant >= 0),
          PRIMARY KEY (famille_id, code)
        );
INSERT INTO "palier" VALUES('79bed6b9ae88758f766fd3e703501b5b','A',10000);
INSERT INTO "palier" VALUES('79bed6b9ae88758f766fd3e703501b5b','B',5000);
INSERT INTO "palier" VALUES('79bed6b9ae88758f766fd3e703501b5b','C',2000);
CREATE TABLE participant (
          cagnotte_id TEXT NOT NULL REFERENCES cagnotte(id),
          membre_id TEXT NOT NULL REFERENCES membre(id),
          attendu INTEGER,
          PRIMARY KEY (cagnotte_id, membre_id)
        );
INSERT INTO "participant" VALUES('4fa278f9dccc1e345ed1794702dd4549','b1abcec260ff5b059cea0716ceb578b6',2000);
INSERT INTO "participant" VALUES('4fa278f9dccc1e345ed1794702dd4549','6067eab709eaad7f5c17e0626716f345',2000);
INSERT INTO "participant" VALUES('4fa278f9dccc1e345ed1794702dd4549','703c88a73b49c98303d792bf53265198',2000);
CREATE TABLE periode (
          famille_id TEXT NOT NULL REFERENCES famille(id),
          debut TEXT NOT NULL,
          mois INTEGER NOT NULL,
          limite TEXT NOT NULL,
          PRIMARY KEY (famille_id, debut)
        );
INSERT INTO "periode" VALUES('79bed6b9ae88758f766fd3e703501b5b','2026-12-01',1,'2026-12-10');
CREATE TABLE photo (
          id TEXT PRIMARY KEY,
          octets BLOB NOT NULL
        );
INSERT INTO "photo" VALUES('ad686d7df71bcc2d8089366fd5e6aa1f',X'010203');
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
INSERT INTO "sqlite_sequence" VALUES('historique',15);
INSERT INTO "sqlite_sequence" VALUES('operation',6);
COMMIT;
PRAGMA user_version = 4;
