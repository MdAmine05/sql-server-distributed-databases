-- Execute sur : SRV-AD (SSMS)
-- Le portable est HORS DOMAINE : il ne peut pas utiliser l'authentification Windows.
-- On active le mode mixte et on cree un compte SQL en lecture seule.
EXEC xp_instance_regwrite N'HKEY_LOCAL_MACHINE',
     N'Software\Microsoft\MSSQLServer\MSSQLServer', N'LoginMode', REG_DWORD, 2;
-- Redemarrer le service SQL Server (puis SQL Server Agent) pour appliquer le changement.

CREATE LOGIN ssis_user WITH PASSWORD = '<mot_de_passe>', CHECK_POLICY = OFF;
USE BD1;
CREATE USER ssis_user FOR LOGIN ssis_user;
ALTER ROLE db_datareader ADD MEMBER ssis_user;
