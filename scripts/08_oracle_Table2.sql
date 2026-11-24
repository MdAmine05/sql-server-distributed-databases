-- Execute sur : VM Oracle (PuTTY -> su - oracle -> sqlplus / as sysdba, puis ALTER SESSION SET CONTAINER = FREEPDB1)
-- Etape 8 : utilisateur amine et table Table2
CREATE USER amine IDENTIFIED BY "<mot_de_passe>";
GRANT CONNECT, RESOURCE TO amine;
ALTER USER amine QUOTA UNLIMITED ON USERS;

-- Puis connecte en amine : sqlplus amine@localhost:1521/FREEPDB1
CREATE TABLE Table2 (ref NUMBER(10), article VARCHAR2(20));
INSERT INTO Table2 VALUES (1,'Clavier');
INSERT INTO Table2 VALUES (2,'Souris');
INSERT INTO Table2 VALUES (3,'Ecran');
COMMIT;
SELECT * FROM Table2;
