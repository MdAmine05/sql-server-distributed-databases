-- Execute sur : portable (SSMS), base BD3
USE BD3;
-- Test A : COMMIT, les deux serveurs sont modifies
SET XACT_ABORT ON;
BEGIN DISTRIBUTED TRANSACTION;
  INSERT INTO SRV_AD.BD1.dbo.Clients1 VALUES (5,    N'Hamdi',   N'Meknes');
  INSERT INTO dbo.Clients2            VALUES (1005, N'Idrissi', N'Marrakech');
COMMIT TRANSACTION;

-- Test B : erreur forcee (cle primaire 1001 en double) => ROLLBACK sur les DEUX serveurs
SET XACT_ABORT ON;
BEGIN TRY
  BEGIN DISTRIBUTED TRANSACTION;
    INSERT INTO SRV_AD.BD1.dbo.Clients1 VALUES (6,    N'Test6',    N'Tanger');
    INSERT INTO dbo.Clients2            VALUES (1006, N'Test1006', N'Tanger');
    INSERT INTO dbo.Clients2            VALUES (1001, N'Doublon',  N'Tanger');   -- erreur voulue
  COMMIT TRANSACTION;
END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
  PRINT 'Annulation : ' + ERROR_MESSAGE();
END CATCH;

-- Verification : aucune des deux lignes n'existe
SELECT * FROM SRV_AD.BD1.dbo.Clients1 WHERE IdClient = 6;      -- 0 ligne
SELECT * FROM dbo.Clients2            WHERE IdClient = 1006;   -- 0 ligne
