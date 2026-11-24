-- Execute dans : psql (SQL Shell) sur le portable
-- Etape 10 : base bd4 avec une table de destination par table source
CREATE DATABASE bd4;
\c bd4
CREATE TABLE table1_sqlserver (id  INT PRIMARY KEY, nom     VARCHAR(20));
CREATE TABLE table2_oracle    (ref INT PRIMARY KEY, article VARCHAR(20));
CREATE TABLE table3_db2       (num INT PRIMARY KEY, lib     VARCHAR(20));
