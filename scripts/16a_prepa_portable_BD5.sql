-- Execute sur : portable (SSMS)
-- Etape 16 : base d'abonne BD5 et compte pour l'agent de distribution
CREATE DATABASE BD5;
GO
CREATE LOGIN repl_user WITH PASSWORD = '<mot_de_passe>', CHECK_POLICY = OFF;
USE BD5;
CREATE USER repl_user FOR LOGIN repl_user;
ALTER ROLE db_owner ADD MEMBER repl_user;
