-- 1) Execute sur : SRV-AD (SSMS) -- modifications sur l'editeur
USE BD1;
INSERT INTO dbo.Table1 VALUES (4, N'Dina');
UPDATE dbo.Table1 SET nom = N'Bob MODIFIE' WHERE id = 2;

-- 2) Execute sur : portable (SSMS) -- quelques secondes plus tard, l'abonne est a jour
SELECT * FROM BD5.dbo.Table1 ORDER BY id;
SELECT * FROM SRV_AD.BD1.dbo.Table1 EXCEPT SELECT * FROM BD5.dbo.Table1;   -- 0 ligne : copies identiques
