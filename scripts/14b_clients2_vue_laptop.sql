-- Execute sur : portable (SSMS), base BD3
-- Etape 14 : partition 2 (1001 a 2000), vue distribuee et insertion a travers la vue
USE BD3;
CREATE TABLE dbo.Clients2 (
  IdClient INT          NOT NULL,
  Nom      NVARCHAR(50) NOT NULL,
  Ville    NVARCHAR(50) NULL,
  CONSTRAINT PK_Clients2    PRIMARY KEY (IdClient),
  CONSTRAINT CK_Clients2_Id CHECK (IdClient BETWEEN 1001 AND 2000));
INSERT INTO dbo.Clients2 VALUES (1001,N'Daoudi',N'Tanger'),(1002,N'Essaidi',N'Casablanca'),(1003,N'Fassi',N'Agadir');
GO
-- Vue partitionnee distribuee : reconstitue la table complete
CREATE VIEW dbo.VueClients AS
  SELECT IdClient, Nom, Ville FROM SRV_AD.BD1.dbo.Clients1
  UNION ALL
  SELECT IdClient, Nom, Ville FROM dbo.Clients2;
GO
SELECT * FROM dbo.VueClients ORDER BY IdClient;

-- Editions Standard Developer : INSERT direct dans la vue = erreur 4451
-- (la vue distribuee modifiable demande l'edition Enterprise).
-- Contournement : declencheur INSTEAD OF qui route chaque ligne selon son identifiant.
GO
CREATE TRIGGER dbo.trg_VueClients_Insert ON dbo.VueClients INSTEAD OF INSERT AS
BEGIN
  SET NOCOUNT ON; SET XACT_ABORT ON;
  IF EXISTS (SELECT 1 FROM inserted WHERE IdClient NOT BETWEEN 1 AND 2000)
     THROW 50010, 'IdClient hors plage (1..2000)', 1;
  INSERT INTO SRV_AD.BD1.dbo.Clients1 SELECT IdClient,Nom,Ville FROM inserted WHERE IdClient BETWEEN 1    AND 1000;
  INSERT INTO dbo.Clients2            SELECT IdClient,Nom,Ville FROM inserted WHERE IdClient BETWEEN 1001 AND 2000;
END;
GO
-- Test : une ligne va sur SRV-AD, l'autre sur le portable
INSERT INTO dbo.VueClients VALUES (4,N'Daoud',N'Oujda'), (1004,N'Ghazi',N'Tetouan');
SELECT * FROM dbo.VueClients ORDER BY IdClient;
