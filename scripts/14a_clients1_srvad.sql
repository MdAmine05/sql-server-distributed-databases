-- Execute sur : SRV-AD (SSMS), base BD1
-- Etape 14 : partition 1 (identifiants 1 a 1000)
USE BD1;
CREATE TABLE dbo.Clients1 (
  IdClient INT          NOT NULL,
  Nom      NVARCHAR(50) NOT NULL,
  Ville    NVARCHAR(50) NULL,
  CONSTRAINT PK_Clients1    PRIMARY KEY (IdClient),
  CONSTRAINT CK_Clients1_Id CHECK (IdClient BETWEEN 1 AND 1000));
INSERT INTO dbo.Clients1 VALUES (1,N'Alami',N'Tanger'),(2,N'Benani',N'Rabat'),(3,N'Chraibi',N'Fes');
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Clients1 TO ssis_user;
