-- Execute sur : SRV-AD (SSMS)
-- Etapes 4 et 5 : acces a SQL Server et droit de creer des bases
CREATE LOGIN [BAZZA\amine] FROM WINDOWS;
ALTER SERVER ROLE dbcreator ADD MEMBER [BAZZA\amine];

-- Verification
SELECT name, type_desc FROM sys.server_principals WHERE name = N'BAZZA\amine';
SELECT IS_SRVROLEMEMBER('dbcreator', N'BAZZA\amine');   -- 1
