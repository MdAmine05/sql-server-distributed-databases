-- Execute sur : CLIENT-W10 (SSMS, connecte a SRV-AD, compte BAZZA\amine)
-- Etape 7 : base BD1 et table Table1
CREATE DATABASE BD1;
GO
USE BD1;
CREATE TABLE Table1 (id INT PRIMARY KEY, nom VARCHAR(20));
INSERT INTO Table1 VALUES (1,'Alice'),(2,'Bob'),(3,'Chris');
SELECT * FROM Table1;
