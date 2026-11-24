-- Execute sur : portable (SSMS)
-- Etape 13 : deux serveurs lies, requetes directes et requete combinee
USE master;
GO
-- 1) Serveur lie vers le SQL Server de Windows Server
EXEC sp_addlinkedserver @server = N'SRV_AD', @srvproduct = N'', @provider = N'MSOLEDBSQL',
     @datasrc = N'192.168.56.10', @provstr = N'Encrypt=Optional;TrustServerCertificate=Yes';
EXEC sp_addlinkedsrvlogin @rmtsrvname = N'SRV_AD', @useself = N'False', @locallogin = NULL,
     @rmtuser = N'ssis_user', @rmtpassword = N'<mot_de_passe>';

-- 2) Serveur lie vers Oracle
EXEC master.dbo.sp_MSset_oledb_prop N'OraOLEDB.Oracle', N'AllowInProcess', 1;
EXEC master.dbo.sp_MSset_oledb_prop N'OraOLEDB.Oracle', N'DynamicParameters', 1;
EXEC sp_addlinkedserver @server = N'ORA_VM', @srvproduct = N'Oracle',
     @provider = N'OraOLEDB.Oracle', @datasrc = N'ORCL_VM';
EXEC sp_addlinkedsrvlogin @rmtsrvname = N'ORA_VM', @useself = N'False', @locallogin = NULL,
     @rmtuser = N'AMINE', @rmtpassword = N'<mot_de_passe>';
GO
-- Tests de connexion
EXEC sp_testlinkedserver N'SRV_AD';
EXEC sp_testlinkedserver N'ORA_VM';

-- Interrogation directe de Table1 (nom en 4 parties, puis OPENQUERY)
SELECT * FROM SRV_AD.BD1.dbo.Table1;
SELECT * FROM OPENQUERY(SRV_AD, 'SELECT * FROM BD1.dbo.Table1');

-- Interrogation directe de Table2 (la partie "base" est vide pour Oracle)
SELECT * FROM ORA_VM..AMINE.TABLE2;
SELECT * FROM OPENQUERY(ORA_VM, 'SELECT * FROM AMINE.TABLE2');

-- Requete combinee SQL Server + Oracle
SELECT t1.id, t1.nom, t2.ARTICLE
FROM SRV_AD.BD1.dbo.Table1 AS t1
JOIN ORA_VM..AMINE.TABLE2  AS t2 ON t2.REF = t1.id
ORDER BY t1.id;
