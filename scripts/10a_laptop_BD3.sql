-- Execute sur : portable HpVictus (SSMS)
-- Etape 10 : base BD3 avec une table de destination par table source
CREATE DATABASE BD3;
GO
USE BD3;
CREATE TABLE Table1_SQLServer (id  INT PRIMARY KEY, nom     VARCHAR(20));
CREATE TABLE Table2_Oracle    (ref INT PRIMARY KEY, article VARCHAR(20));
CREATE TABLE Table3_Db2       (num INT PRIMARY KEY, lib     VARCHAR(20));
