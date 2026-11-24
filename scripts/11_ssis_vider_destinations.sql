-- Etape 11 : taches "Execute SQL" placées AVANT les flux de donnees de package1
-- => le package peut etre relance sans creer de doublons.

-- Tache "Vider BD3" (SQL Server du portable)
TRUNCATE TABLE dbo.Table1_SQLServer;
TRUNCATE TABLE dbo.Table2_Oracle;
TRUNCATE TABLE dbo.Table3_Db2;

-- Tache "Vider BD4" (PostgreSQL, via ODBC)
-- TRUNCATE TABLE table1_sqlserver, table2_oracle, table3_db2;

-- Droits pour que SQL Server Agent (compte LocalSystem) puisse executer le package
-- Execute sur : portable (SSMS), base BD3
USE BD3;
CREATE USER [NT AUTHORITY\SYSTEM] FOR LOGIN [NT AUTHORITY\SYSTEM];
ALTER ROLE db_datareader ADD MEMBER [NT AUTHORITY\SYSTEM];
ALTER ROLE db_datawriter ADD MEMBER [NT AUTHORITY\SYSTEM];
ALTER ROLE db_ddladmin   ADD MEMBER [NT AUTHORITY\SYSTEM];   -- necessaire pour TRUNCATE
