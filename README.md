<h1 align="center">Bases de données distribuées avec SQL Server</h1>
<p align="center"><b>Projet final : Administration des bases de données distribuées et clusters Big Data</b><br>
Master Sécurité Informatique et Big Data · FST Tanger · Université Abdelmalek Essaâdi</p>
<p align="center">
<img src="https://img.shields.io/badge/SQL%20Server-2025-CC2927?logo=microsoftsqlserver&logoColor=white" alt="SQL Server 2025">
<img src="https://img.shields.io/badge/Oracle-26ai%20Free-F80000?logo=oracle&logoColor=white" alt="Oracle 26ai Free">
<img src="https://img.shields.io/badge/Db2-12.1.5-052FAD?logo=ibm&logoColor=white" alt="Db2 12.1.5">
<img src="https://img.shields.io/badge/PostgreSQL-18-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL 18">
<img src="https://img.shields.io/badge/SSIS-Visual%20Studio%202026-5C2D91?logo=visualstudio&logoColor=white" alt="SSIS">
<img src="https://img.shields.io/badge/VirtualBox-7.2.22-183A61?logo=virtualbox&logoColor=white" alt="VirtualBox">
</p>

> **Auteur :** BAZZA Mohamed Amine · **Encadrant :** Prof. C. El Amrani

---

## 📚 Sommaire
1. [Objectif du projet](#-objectif-du-projet)
2. [Architecture](#-architecture)
3. [Logiciels et versions](#-logiciels-et-versions)
4. [Étapes 1 à 5 : Windows Server, Active Directory, SQL Server](#étapes-1-à-5--windows-server-active-directory-sql-server)
5. [Étapes 6 et 7 : client Windows 10](#étapes-6-et-7--client-windows-10)
6. [Étapes 8 à 10 : Oracle, Db2, outils du portable](#étapes-8-à-10--oracle-db2-outils-du-portable)
7. [Étape 11 : package SSIS](#étape-11--package-ssis-package1)
8. [Étape 12 : job SQL Server Agent et e-mail](#étape-12--job-sql-server-agent-job1-et-database-mail)
9. [Étape 13 : serveurs liés](#étape-13--serveurs-liés)
10. [Étape 14 : vue partitionnée distribuée](#étape-14--vue-partitionnée-distribuée)
11. [Étape 15 : MSDTC et transaction distribuée](#étape-15--msdtc-et-transaction-distribuée)
12. [Étape 16 : réplication transactionnelle](#étape-16--réplication-transactionnelle)
13. [Problèmes rencontrés et solutions](#-problèmes-rencontrés-et-solutions)
14. [Structure du dépôt](#-structure-du-dépôt)

---

## 🎯 Objectif du projet
Construire un petit **système de bases de données distribuées** : plusieurs serveurs et plusieurs SGBD (SQL Server, Oracle, Db2, PostgreSQL) qui communiquent entre eux, puis y appliquer des mécanismes d'administration :

| Besoin | Outil utilisé |
|---|---|
| Rassembler des données de sources différentes | **SSIS** (package1) |
| Automatiser et être prévenu | **SQL Server Agent** + **Database Mail** |
| Interroger plusieurs serveurs dans une seule requête | **Serveurs liés** (linked servers) |
| Répartir une table sur deux serveurs | **Vue partitionnée distribuée** |
| Modifier plusieurs serveurs de façon fiable | **MSDTC** (transaction distribuée) |
| Copier automatiquement les changements | **Réplication transactionnelle** |

Le domaine Active Directory porte le nom de famille (`bazza.local`) et l'identifiant de connexion est le prénom (`amine`), comme demandé dans le sujet.

## 🏗️ Architecture
Tout tourne sur un seul ordinateur portable (**HpVictus**, Windows 11) avec VirtualBox. Les machines communiquent par un réseau privé *host-only* `192.168.56.0/24`.

```mermaid
flowchart LR
  subgraph P["💻 Portable HpVictus : 192.168.56.1 (Windows 11)"]
    SS["SQL Server 2025<br/>BD3 · BD5 · Clients2"]
    SSIS["Visual Studio + SSIS<br/>package1"]
    DB2["Db2 12.1.5<br/>BD2 · Table3"]
    PG["PostgreSQL 18<br/>bd4"]
  end
  subgraph V["🖥️ VirtualBox"]
    AD["SRV-AD : 192.168.56.10<br/>Windows Server 2025<br/>AD bazza.local + SQL Server<br/>BD1 · Table1 · Clients1"]
    CL["CLIENT-W10 : 192.168.56.20<br/>Windows 10"]
    OR["ora-srv : 192.168.56.30<br/>Oracle Linux 9.8<br/>Oracle Free · Table2"]
  end
  CL -- "domaine bazza.local" --> AD
  SSIS -- "ssis_user (SQL)" --> AD
  SSIS -- "OLE DB" --> OR
  SSIS -- "ODBC" --> DB2
  SSIS -- "ODBC" --> PG
  SS -- "serveur lié SRV_AD" --> AD
  SS -- "serveur lié ORA_VM" --> OR
  AD -- "réplication transactionnelle" --> SS
```

| Machine | Adresse IP | Rôle | Système |
|---|---|---|---|
| HpVictus (portable) | 192.168.56.1 | SQL Server, Db2, PostgreSQL, Visual Studio/SSIS | Windows 11 |
| SRV-AD | 192.168.56.10 | Contrôleur de domaine + SQL Server | Windows Server 2025 |
| CLIENT-W10 | 192.168.56.20 | Poste client du domaine | Windows 10 (22H2) |
| ora-srv | 192.168.56.30 | Oracle Database Free | Oracle Linux 9.8 |

> **Le portable n'est pas dans le domaine.** Il ne peut donc pas utiliser l'authentification Windows pour joindre SQL Server sur SRV-AD. Solution : mode mixte activé sur SRV-AD et compte SQL en lecture seule `ssis_user`, utilisé par SSIS, les serveurs liés et la réplication.

## 🧰 Logiciels et versions
| Logiciel | Version |
|---|---|
| VirtualBox | 7.2.22 (avec Extension Pack) |
| Windows Server | 2025, évaluation 180 jours (build 26100) |
| Windows 10 | 22H2 |
| Oracle Linux | 9.8 |
| SQL Server | 2025 Developer (Standard Developer) : 17.0.1000.7 sur SRV-AD, 17.0.1155.3 sur le portable |
| Visual Studio Community | 2026 + extension SSIS Projects |
| Oracle Database | Oracle AI Database 26ai Free (23.26.3) |
| Pilote Oracle pour SSIS | ODAC 19c (19.32) |
| Db2 | Community Edition 12.1.5 |
| PostgreSQL | 18.7 (+ pilote ODBC `psqlodbc`) |

---

## Étapes 1 à 5 : Windows Server, Active Directory, SQL Server
**Concept.** *Active Directory* est l'annuaire central d'un domaine Windows : il gère les comptes et l'authentification (Kerberos). Un *login Windows* dans SQL Server relie un compte du domaine à l'accès au serveur. Le rôle `dbcreator` donne le droit de créer des bases.

**Ce qui a été fait.** Windows Server dans une VM, rôle AD DS (domaine `bazza.local`), utilisateur `amine`, SQL Server Developer en authentification Windows, puis login `BAZZA\amine` avec le rôle `dbcreator`.

<p align="center"><img src="screenshots/01_Step1_WinServer_ServerManager.png" alt="Étape 1 : Windows Server (WinServer-BAZZA)" width="600"><br><em>Étape 1 : Windows Server (WinServer-BAZZA)</em></p>

<p align="center"><img src="screenshots/02_Step2_AD_user_amine.png" alt="Étape 2 : domaine bazza.local et utilisateur Amine" width="550"><br><em>Étape 2 : domaine bazza.local et utilisateur Amine</em></p>

<details>
<summary>📄 <code>scripts/02_active_directory.ps1</code></summary>

```powershell
# Execute sur : SRV-AD (PowerShell en administrateur)
# Etape 2 : creer le domaine bazza.local puis l'utilisateur amine
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName "bazza.local" -DomainNetbiosName "BAZZA"

# Apres le redemarrage :
New-ADUser -Name "Amine" -SamAccountName "amine" -UserPrincipalName "amine@bazza.local" `
           -AccountPassword (Read-Host -AsSecureString "Mot de passe") -Enabled $true

# Verification
Get-ADDomain | Select Name, DNSRoot
Get-ADUser amine | Select Name, Enabled
```

</details>

<details>
<summary>📄 <code>scripts/03-05_sql_login.sql</code></summary>

```sql
-- Execute sur : SRV-AD (SSMS)
-- Etapes 4 et 5 : acces a SQL Server et droit de creer des bases
CREATE LOGIN [BAZZA\amine] FROM WINDOWS;
ALTER SERVER ROLE dbcreator ADD MEMBER [BAZZA\amine];

-- Verification
SELECT name, type_desc FROM sys.server_principals WHERE name = N'BAZZA\amine';
SELECT IS_SRVROLEMEMBER('dbcreator', N'BAZZA\amine');   -- 1
```

</details>


<p align="center"><img src="screenshots/03_Steps3-5_SQL_login_amine_dbcreator.png" alt="Étapes 3 à 5 : login BAZZA\amine avec dbcreator sur SRV-AD" width="700"><br><em>Étapes 3 à 5 : login BAZZA\amine avec dbcreator sur SRV-AD</em></p>


## Étapes 6 et 7 : client Windows 10
**Concept.** Pour rejoindre un domaine, un poste doit utiliser le serveur AD comme **serveur DNS** : c'est lui qui sait retrouver `bazza.local`. Ensuite, l'utilisateur du domaine se connecte avec `bazza\amine`.

**Ce qui a été fait.** Windows 10 joint au domaine (DNS = `192.168.56.10`), connexion avec `amine`, puis, depuis SSMS sur le client, création de `BD1` et `Table1` sur SRV-AD.

<p align="center"><img src="screenshots/04_Step7_Client_domain_join_amine.png" alt="Client Windows 10 dans le domaine (whoami : bazza\amine)" width="700"><br><em>Client Windows 10 dans le domaine (whoami : bazza\amine)</em></p>

<details>
<summary>📄 <code>scripts/07_client_BD1_Table1.sql</code></summary>

```sql
-- Execute sur : CLIENT-W10 (SSMS, connecte a SRV-AD, compte BAZZA\amine)
-- Etape 7 : base BD1 et table Table1
CREATE DATABASE BD1;
GO
USE BD1;
CREATE TABLE Table1 (id INT PRIMARY KEY, nom VARCHAR(20));
INSERT INTO Table1 VALUES (1,'Alice'),(2,'Bob'),(3,'Chris');
SELECT * FROM Table1;
```

</details>

<p align="center"><img src="screenshots/05_Step7_SSMS_client_BD1_Table1.png" alt="Création de BD1 / Table1 depuis le client" width="700"><br><em>Création de BD1 / Table1 depuis le client</em></p>


## Étapes 8 à 10 : Oracle, Db2, outils du portable
**Concept.** Trois SGBD différents hébergent chacun une table source : **Table1** (SQL Server), **Table2** (Oracle) et **Table3** (Db2). Le portable reçoit SQL Server, PostgreSQL, Visual Studio/SSIS et les pilotes (ODBC, OLE DB) pour joindre tout le monde.

**Ce qui a été fait.** Oracle Free sous Oracle Linux (port 1521 ouvert) avec l'utilisateur `amine` et `Table2` ; Db2 sur le portable avec `BD2` et `Table3` ; bases de destination `BD3` (SQL Server) et `bd4` (PostgreSQL) ; mode mixte sur SRV-AD avec le compte `ssis_user`.

<details>
<summary>📄 <code>scripts/08_oracle_Table2.sql</code></summary>

```sql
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
```

</details>

<p align="center"><img src="screenshots/06_Step8_Oracle_VM_Table2.png" alt="Oracle : base et Table2" width="650"><br><em>Oracle : base et Table2</em></p>

<details>
<summary>📄 <code>scripts/09_db2_Table3.txt</code></summary>

```text
Execute dans : fenetre "DB2 CLP" (Db2 Command Window - Administrator) sur le portable
Etape 9 : base BD2 et table Table3

db2 create database BD2
db2 connect to BD2
db2 "create table Table3 (num int, lib varchar(20))"
db2 "insert into Table3 values (1,'Livre'),(2,'Stylo'),(3,'Cahier')"
db2 "grant select on table amine.Table3 to user db2admin"
db2 "select * from Table3"
```

</details>

<p align="center"><img src="screenshots/07_Step9_Db2_BD2_Table3.png" alt="Db2 : BD2 et Table3" width="650"><br><em>Db2 : BD2 et Table3</em></p>

<details>
<summary>📄 <code>scripts/10a_laptop_BD3.sql</code></summary>

```sql
-- Execute sur : portable HpVictus (SSMS)
-- Etape 10 : base BD3 avec une table de destination par table source
CREATE DATABASE BD3;
GO
USE BD3;
CREATE TABLE Table1_SQLServer (id  INT PRIMARY KEY, nom     VARCHAR(20));
CREATE TABLE Table2_Oracle    (ref INT PRIMARY KEY, article VARCHAR(20));
CREATE TABLE Table3_Db2       (num INT PRIMARY KEY, lib     VARCHAR(20));
```

</details>

<details>
<summary>📄 <code>scripts/10b_postgres_bd4.sql</code></summary>

```sql
-- Execute dans : psql (SQL Shell) sur le portable
-- Etape 10 : base bd4 avec une table de destination par table source
CREATE DATABASE bd4;
\c bd4
CREATE TABLE table1_sqlserver (id  INT PRIMARY KEY, nom     VARCHAR(20));
CREATE TABLE table2_oracle    (ref INT PRIMARY KEY, article VARCHAR(20));
CREATE TABLE table3_db2       (num INT PRIMARY KEY, lib     VARCHAR(20));
```

</details>

<details>
<summary>📄 <code>scripts/10c_srvad_mode_mixte.sql</code></summary>

```sql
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
```

</details>

<p align="center"><img src="screenshots/08_Step10_Host_SQLServer_instance.png" alt="Instance SQL Server du portable" width="700"><br><em>Instance SQL Server du portable</em></p>

<p align="center"><img src="screenshots/09_Step10_Host_services_tools_sql_server.png" alt="Services SQL Server, Agent et SSIS" width="700"><br><em>Services SQL Server, Agent et SSIS</em></p>


## Étape 11 : package SSIS (`package1`)
**Concept.** *SSIS* est l'outil d'**ETL** (extraire, transformer, charger) de SQL Server. Un package contient un **Control Flow** (l'ordre des tâches, reliées par des flèches vertes = « si la précédente a réussi ») et des **Data Flows** (le détail d'une copie : source → transformation → destinations).

**Ce qui a été fait.** `package1` lit `Table1`, `Table2` et `Table3`, puis écrit chacune dans `BD3` (SQL Server), `bd4` (PostgreSQL) et le fichier `Data1.txt` (9 lignes, deux colonnes).

```
Vider BD3 → Vider BD4 → DFT Table1 → DFT Table2 → DFT Table3
```
Dans chaque Data Flow : **source → (Data Conversion pour Oracle et Db2) → Multicast → 3 destinations** (OLE DB `BD3`, ODBC `bd4`, fichier plat).

- **Sans doublons :** deux tâches `TRUNCATE` vident les destinations avant chaque chargement. On peut relancer le package autant de fois que l'on veut.
- **Connexion du portable à SQL Server sur Windows Server :** le portable est hors domaine, donc la source utilise l'authentification SQL (`ssis_user`) sur `192.168.56.10`.
- Oracle : fournisseur OLE DB + alias `ORCL_VM` ; Db2 et PostgreSQL : ODBC. Visual Studio doit être lancé **en administrateur** pour Db2.
- Mots de passe du projet protégés par `EncryptSensitiveWithPassword`.

<details>
<summary>📄 <code>scripts/11_ssis_vider_destinations.sql</code></summary>

```sql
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
```

</details>

<p align="center"><img src="screenshots/13_Step11_package1_ControlFlow_green.png" alt="Control Flow : vidage des tables, puis trois flux de données" width="750"><br><em>Control Flow : vidage des tables, puis trois flux de données</em></p>

<p align="center"><img src="screenshots/15_Step11_package1_DataFlow2.png" alt="Data Flow de Table2 : conversion, Multicast, trois destinations" width="650"><br><em>Data Flow de Table2 : conversion, Multicast, trois destinations</em></p>

<p align="center"><img src="screenshots/17_Step11_package1_results_2runs.png" alt="Deux exécutions : 3 lignes par table, pas de doublons" width="750"><br><em>Deux exécutions : 3 lignes par table, pas de doublons</em></p>


## Étape 12 : job SQL Server Agent (`job1`) et Database Mail
**Concept.** **SQL Server Agent** est le planificateur de SQL Server. **Database Mail** envoie des e-mails depuis SQL Server, et un **opérateur** est le destinataire des alertes.

**Ce qui a été fait.** `job1` lance `package1.dtsx` (étape de type SSIS). Planning **toutes les heures**, testé d'abord **toutes les 10 secondes**. Database Mail (profil `profile1`, compte Gmail) et l'opérateur `AdminDBA` envoient un e-mail à la fin de chaque exécution.

> Pendant le test à 10 s, une exécution dure environ 10 s et l'Agent ne relance pas un job qui tourne déjà : en pratique, une exécution a lieu environ toutes les 20 s.

<details>
<summary>📄 <code>scripts/12_job1.sql</code></summary>

```sql
-- Execute sur : portable (SSMS)
-- Etape 12 : job1 lance package1, envoie un mail a l'operateur AdminDBA
USE msdb;
GO
EXEC dbo.sp_add_job @job_name = N'job1', @enabled = 1,
     @description = N'Execute package1 (SQL Server, Oracle, Db2 vers BD3, PostgreSQL et Data1.txt)';

EXEC dbo.sp_add_jobstep @job_name = N'job1', @step_name = N'Run package1', @subsystem = N'SSIS',
     @command = N'/FILE "C:\Projet\Projet_BAZZA\Projet_BAZZA\package1.dtsx" /DECRYPT "<mot_de_passe_du_projet>"',
     @on_success_action = 1,   -- quitter avec succes
     @on_fail_action    = 2;   -- quitter avec echec

EXEC dbo.sp_add_jobserver @job_name = N'job1', @server_name = N'(local)';

-- E-mail a l'operateur AdminDBA apres chaque execution (3 = toujours)
EXEC dbo.sp_update_job @job_name = N'job1', @notify_level_email = 3,
     @notify_email_operator_name = N'AdminDBA';

-- Planning de TEST : toutes les 10 secondes
EXEC dbo.sp_add_schedule @schedule_name = N'job1_toutes_les_heures',
     @freq_type = 4, @freq_interval = 1, @freq_subday_type = 2, @freq_subday_interval = 10;
EXEC dbo.sp_attach_schedule @job_name = N'job1', @schedule_name = N'job1_toutes_les_heures';

-- Planning DEFINITIF : toutes les heures
EXEC dbo.sp_update_schedule @name = N'job1_toutes_les_heures',
     @freq_subday_type = 8, @freq_subday_interval = 1;

-- Lancer le job a la main et lire l'historique
EXEC dbo.sp_start_job N'job1';
SELECT TOP 5 h.run_date, h.run_time, h.run_status, h.message
FROM dbo.sysjobhistory h JOIN dbo.sysjobs j ON j.job_id = h.job_id
WHERE j.name = N'job1' AND h.step_id = 0 ORDER BY h.instance_id DESC;   -- run_status = 1 : succes
```

</details>

<details>
<summary>📄 <code>scripts/12_database_mail_test.sql</code></summary>

```sql
-- Execute sur : portable (SSMS)
-- Database Mail : profil profile1 (compte Gmail, mot de passe d'application Google)
-- et operateur AdminDBA sont crees via l'assistant SSMS (Management > Database Mail).
EXEC msdb.dbo.sp_send_dbmail @profile_name = N'profile1', @recipients = N'<adresse_e-mail>',
     @subject = N'Test Database Mail', @body = N'Database Mail fonctionne.';

SELECT TOP 3 send_request_date, recipients, subject, sent_status
FROM msdb.dbo.sysmail_allitems ORDER BY send_request_date DESC;     -- sent_status = sent
```

</details>

<p align="center"><img src="screenshots/18_Step12_job1_success.png" alt="Exécution de job1 : succès" width="700"><br><em>Exécution de job1 : succès</em></p>

<p align="center"><img src="screenshots/21_Step12_job1_schedule_10s.png" alt="Test à 10 secondes" width="700"><br><em>Test à 10 secondes</em></p>

<p align="center"><img src="screenshots/22_Step12_job1_email.png" alt="E-mail reçu à la fin de job1" width="600"><br><em>E-mail reçu à la fin de job1</em></p>

<p align="center"><img src="screenshots/23_Step12_job1_schedule_hourly.png" alt="Planning définitif : toutes les heures" width="700"><br><em>Planning définitif : toutes les heures</em></p>


## Étape 13 : serveurs liés
**Concept.** Un **serveur lié** permet à SQL Server d'interroger un autre serveur comme une table locale. Deux façons : le nom en **quatre parties** (`serveur.base.schéma.table`, SQL Server décide) ou `OPENQUERY` (le serveur distant exécute toute la requête).

**Ce qui a été fait.** `SRV_AD` (SQL Server de Windows Server) et `ORA_VM` (Oracle). Interrogation directe de `Table1` et `Table2` depuis le portable, puis requête **combinée** (jointure SQL Server + Oracle).

<details>
<summary>📄 <code>scripts/13_linked_servers.sql</code></summary>

```sql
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
```

</details>

<p align="center"><img src="screenshots/25_Step13_linkedserver_SRV_AD.png" alt="Interrogation de Table1 via SRV_AD" width="700"><br><em>Interrogation de Table1 via SRV_AD</em></p>

<p align="center"><img src="screenshots/26_Step13_linkedserver_ORA_VM.png" alt="Interrogation de Table2 via ORA_VM" width="700"><br><em>Interrogation de Table2 via ORA_VM</em></p>

<p align="center"><img src="screenshots/27_Step13_requete_combinee.png" alt="Requête combinée SQL Server / Oracle" width="700"><br><em>Requête combinée SQL Server / Oracle</em></p>


## Étape 14 : vue partitionnée distribuée
**Concept.** Le **partitionnement horizontal** répartit les lignes d'une même table sur plusieurs serveurs. Une contrainte `CHECK` définit la plage de chaque partition, et une vue (`UNION ALL`) reconstitue la table complète.

**Ce qui a été fait.** `Clients1` (IdClient 1 à 1000) sur SRV-AD, `Clients2` (1001 à 2000) sur le portable, vue `VueClients`. Le `SELECT` fonctionne, et le plan d'exécution montre que seule la partition utile est interrogée.

### ⚠️ Limite d'édition : la version Enterprise est nécessaire
Une vue partitionnée distribuée n'est **modifiable directement qu'avec les fonctions de l'édition Enterprise** : le moteur route alors chaque ligne vers le bon serveur. Nos deux serveurs sont en **Standard Developer** : un `INSERT` dans la vue donne l'**erreur 4451**.

**Solution :** un déclencheur `INSTEAD OF INSERT` qui envoie chaque ligne vers la bonne table selon son identifiant (1 à 1000 → SRV-AD, 1001 à 2000 → portable) et refuse les identifiants hors plage. Le résultat est le même pour l'utilisateur, mais le routage est fait par notre code et non par le moteur.

<details>
<summary>📄 <code>scripts/14a_clients1_srvad.sql</code></summary>

```sql
-- Execute sur : SRV-AD (SSMS), base BD1
-- Etape 14 : partition 1 (identifiants 1 a 1000)
USE BD1;
CREATE TABLE dbo.Clients1 (
  IdClient INT          NOT NULL,
  Nom      NVARCHAR(50) NOT NULL,
  Ville    NVARCHAR(50) NULL,
  CONSTRAINT PK_Clients1    PRIMARY KEY (IdClient),
  CONSTRAINT CK_Clients1_Id CHECK (IdClient BETWEEN 1 AND 1000));
INSERT INTO dbo.Clients1 VALUES (1,N'Alami',N'Tanger'),(2,N'Benani',N'Rabat'),(3,N'Chraibi',N'Fes');
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Clients1 TO ssis_user;
```

</details>

<details>
<summary>📄 <code>scripts/14b_clients2_vue_laptop.sql</code></summary>

```sql
-- Execute sur : portable (SSMS), base BD3
-- Etape 14 : partition 2 (1001 a 2000), vue distribuee et insertion a travers la vue
USE BD3;
CREATE TABLE dbo.Clients2 (
  IdClient INT          NOT NULL,
  Nom      NVARCHAR(50) NOT NULL,
  Ville    NVARCHAR(50) NULL,
  CONSTRAINT PK_Clients2    PRIMARY KEY (IdClient),
  CONSTRAINT CK_Clients2_Id CHECK (IdClient BETWEEN 1001 AND 2000));
INSERT INTO dbo.Clients2 VALUES (1001,N'Daoudi',N'Tanger'),(1002,N'Essaidi',N'Casablanca'),(1003,N'Fassi',N'Agadir');
GO
-- Vue partitionnee distribuee : reconstitue la table complete
CREATE VIEW dbo.VueClients AS
  SELECT IdClient, Nom, Ville FROM SRV_AD.BD1.dbo.Clients1
  UNION ALL
  SELECT IdClient, Nom, Ville FROM dbo.Clients2;
GO
SELECT * FROM dbo.VueClients ORDER BY IdClient;

-- Editions Standard Developer : INSERT direct dans la vue = erreur 4451
-- (la vue distribuee modifiable demande l'edition Enterprise).
-- Contournement : declencheur INSTEAD OF qui route chaque ligne selon son identifiant.
GO
CREATE TRIGGER dbo.trg_VueClients_Insert ON dbo.VueClients INSTEAD OF INSERT AS
BEGIN
  SET NOCOUNT ON; SET XACT_ABORT ON;
  IF EXISTS (SELECT 1 FROM inserted WHERE IdClient NOT BETWEEN 1 AND 2000)
     THROW 50010, 'IdClient hors plage (1..2000)', 1;
  INSERT INTO SRV_AD.BD1.dbo.Clients1 SELECT IdClient,Nom,Ville FROM inserted WHERE IdClient BETWEEN 1    AND 1000;
  INSERT INTO dbo.Clients2            SELECT IdClient,Nom,Ville FROM inserted WHERE IdClient BETWEEN 1001 AND 2000;
END;
GO
-- Test : une ligne va sur SRV-AD, l'autre sur le portable
INSERT INTO dbo.VueClients VALUES (4,N'Daoud',N'Oujda'), (1004,N'Ghazi',N'Tetouan');
SELECT * FROM dbo.VueClients ORDER BY IdClient;
```

</details>

<p align="center"><img src="screenshots/29_Step14_VueClients_select.png" alt="Lecture de VueClients" width="700"><br><em>Lecture de VueClients</em></p>

<p align="center"><img src="screenshots/34_Step14_edition_Standard.png" alt="Édition des deux serveurs : Standard Developer" width="700"><br><em>Édition des deux serveurs : Standard Developer</em></p>

<p align="center"><img src="screenshots/35_Step14_insert_via_view.png" alt="Insertion via la vue : chaque ligne arrive dans la bonne table" width="750"><br><em>Insertion via la vue : chaque ligne arrive dans la bonne table</em></p>


## Étape 15 : MSDTC et transaction distribuée
**Concept.** Une **transaction** réussit en entier ou échoue en entier (atomicité). **MSDTC** (Distributed Transaction Coordinator) étend cela à plusieurs serveurs avec la **validation en deux phases** : chaque serveur confirme qu'il est prêt, puis le coordinateur donne l'ordre de valider, ou d'annuler partout.

**Ce qui a été fait.** MSDTC configuré sur le portable et sur SRV-AD (accès réseau DTC + pare-feu). **Test A** : insertions validées sur les deux serveurs. **Test B** : erreur volontaire (clé primaire en double) → **aucune** des insertions n'existe, ni sur SRV-AD ni sur le portable.

<details>
<summary>📄 <code>scripts/15a_msdtc.ps1</code></summary>

```powershell
# Execute sur : portable ET SRV-AD (PowerShell en administrateur)
# Etape 15 : configurer MSDTC (acces reseau DTC + pare-feu)
Set-DtcNetworkSetting -DtcName Local -AuthenticationLevel NoAuth `
  -InboundTransactionsEnabled $true -OutboundTransactionsEnabled $true `
  -RemoteClientAccessEnabled $true -RemoteAdministrationAccessEnabled $false -Confirm:$false
Enable-NetFirewallRule -DisplayGroup "Distributed Transaction Coordinator"
Restart-Service MSDTC

# Verification
Get-Service MSDTC
Get-DtcNetworkSetting -DtcName Local | Select InboundTransactionsEnabled, OutboundTransactionsEnabled, AuthenticationLevel
```

</details>

<details>
<summary>📄 <code>scripts/15b_transaction_distribuee.sql</code></summary>

```sql
-- Execute sur : portable (SSMS), base BD3
USE BD3;
-- Test A : COMMIT, les deux serveurs sont modifies
SET XACT_ABORT ON;
BEGIN DISTRIBUTED TRANSACTION;
  INSERT INTO SRV_AD.BD1.dbo.Clients1 VALUES (5,    N'Hamdi',   N'Meknes');
  INSERT INTO dbo.Clients2            VALUES (1005, N'Idrissi', N'Marrakech');
COMMIT TRANSACTION;

-- Test B : erreur forcee (cle primaire 1001 en double) => ROLLBACK sur les DEUX serveurs
SET XACT_ABORT ON;
BEGIN TRY
  BEGIN DISTRIBUTED TRANSACTION;
    INSERT INTO SRV_AD.BD1.dbo.Clients1 VALUES (6,    N'Test6',    N'Tanger');
    INSERT INTO dbo.Clients2            VALUES (1006, N'Test1006', N'Tanger');
    INSERT INTO dbo.Clients2            VALUES (1001, N'Doublon',  N'Tanger');   -- erreur voulue
  COMMIT TRANSACTION;
END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
  PRINT 'Annulation : ' + ERROR_MESSAGE();
END CATCH;

-- Verification : aucune des deux lignes n'existe
SELECT * FROM SRV_AD.BD1.dbo.Clients1 WHERE IdClient = 6;      -- 0 ligne
SELECT * FROM dbo.Clients2            WHERE IdClient = 1006;   -- 0 ligne
```

</details>

<p align="center"><img src="screenshots/36_Step15_DTC_commit.png" alt="Test A : validation sur les deux serveurs" width="700"><br><em>Test A : validation sur les deux serveurs</em></p>

<p align="center"><img src="screenshots/37_Step15_DTC_rollback.png" alt="Test B : erreur, annulation sur les deux serveurs" width="700"><br><em>Test B : erreur, annulation sur les deux serveurs</em></p>


## Étape 16 : réplication transactionnelle
**Concept.** La **réplication** copie automatiquement des données d'un serveur à un autre. Trois rôles : l'**éditeur** (la source), le **distributeur** (qui transmet) et l'**abonné** (la copie). En mode *transactionnel*, une copie initiale (**snapshot**) est faite au départ, puis seuls les changements (`INSERT`, `UPDATE`, `DELETE`) sont envoyés, presque en temps réel. Trois agents travaillent : instantané, lecture du journal, distribution. Une clé primaire est obligatoire.

**Ce qui a été fait.** Éditeur : `BD1` sur SRV-AD (aussi distributeur), publication `Pub_Table1` (article `Table1`). Abonné : `BD5` sur le portable (abonnement *push* avec `repl_user`). Une insertion et une modification sur SRV-AD sont apparues dans `BD5` en quelques secondes.

<details>
<summary>📄 <code>scripts/16a_prepa_portable_BD5.sql</code></summary>

```sql
-- Execute sur : portable (SSMS)
-- Etape 16 : base d'abonne BD5 et compte pour l'agent de distribution
CREATE DATABASE BD5;
GO
CREATE LOGIN repl_user WITH PASSWORD = '<mot_de_passe>', CHECK_POLICY = OFF;
USE BD5;
CREATE USER repl_user FOR LOGIN repl_user;
ALTER ROLE db_owner ADD MEMBER repl_user;
```

</details>

<details>
<summary>📄 <code>scripts/16b_prepa_srvad.ps1</code></summary>

```powershell
# Execute sur : SRV-AD (PowerShell en administrateur)
# 1) SRV-AD doit retrouver le portable par son nom
Add-Content C:\Windows\System32\drivers\etc\hosts "192.168.56.1 HpVictus"

# 2) L'agent d'instantane doit pouvoir ecrire dans ReplData (sinon : "Access ... is denied")
icacls "C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\ReplData" /grant "NT Service\SQLSERVERAGENT:(OI)(CI)M"
```

</details>

<details>
<summary>📄 <code>scripts/16c_replication_transactionnelle.sql</code></summary>

```sql
-- Execute sur : SRV-AD (SSMS)
-- Etape 16 : replication transactionnelle de Table1 (BD1, editeur) vers BD5 (portable, abonne)

-- 1) Distributeur (SRV-AD est son propre distributeur)
USE master;
EXEC sp_adddistributor @distributor = @@SERVERNAME, @password = N'<mot_de_passe>';
EXEC sp_adddistributiondb @database = N'distribution', @security_mode = 1;
EXEC sp_adddistpublisher @publisher = @@SERVERNAME, @distribution_db = N'distribution',
     @security_mode = 1, @trusted = N'false', @thirdparty_flag = 0, @publisher_type = N'MSSQLSERVER',
     @working_directory = N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\ReplData';
EXEC sp_replicationdboption @dbname = N'BD1', @optname = N'publish', @value = N'true';

-- 2) Publication Pub_Table1 (continue) et article Table1
USE BD1;
EXEC sp_addlogreader_agent @job_login = NULL, @job_password = NULL, @publisher_security_mode = 1;
EXEC sp_addpublication @publication = N'Pub_Table1', @status = N'active', @repl_freq = N'continuous',
     @allow_push = N'true', @independent_agent = N'true', @sync_method = N'concurrent';
EXEC sp_addpublication_snapshot @publication = N'Pub_Table1', @frequency_type = 1,
     @publisher_security_mode = 1;
EXEC sp_addarticle @publication = N'Pub_Table1', @article = N'Table1', @source_owner = N'dbo',
     @source_object = N'Table1', @type = N'logbased', @destination_table = N'Table1',
     @destination_owner = N'dbo', @pre_creation_cmd = N'drop', @schema_option = 0x000000000803509F;
EXEC sp_startpublication_snapshot @publication = N'Pub_Table1';   -- copie initiale

-- 3) Abonnement "push" vers BD5 sur le portable
EXEC sp_addsubscription @publication = N'Pub_Table1', @subscriber = N'HpVictus',
     @destination_db = N'BD5', @subscription_type = N'Push', @sync_type = N'automatic',
     @article = N'all', @update_mode = N'read only';
EXEC sp_addpushsubscription_agent @publication = N'Pub_Table1', @subscriber = N'HpVictus',
     @subscriber_db = N'BD5', @subscriber_security_mode = 0,
     @subscriber_login = N'repl_user', @subscriber_password = N'<mot_de_passe>',
     @frequency_type = 64;                                        -- 64 = en continu
```

</details>

<details>
<summary>📄 <code>scripts/16d_replication_test.sql</code></summary>

```sql
-- 1) Execute sur : SRV-AD (SSMS) -- modifications sur l'editeur
USE BD1;
INSERT INTO dbo.Table1 VALUES (4, N'Dina');
UPDATE dbo.Table1 SET nom = N'Bob MODIFIE' WHERE id = 2;

-- 2) Execute sur : portable (SSMS) -- quelques secondes plus tard, l'abonne est a jour
SELECT * FROM BD5.dbo.Table1 ORDER BY id;
SELECT * FROM SRV_AD.BD1.dbo.Table1 EXCEPT SELECT * FROM BD5.dbo.Table1;   -- 0 ligne : copies identiques
```

</details>

<p align="center"><img src="screenshots/38_Step16_distributor_configured.png" alt="Distributeur configuré" width="700"><br><em>Distributeur configuré</em></p>

<p align="center"><img src="screenshots/39_Step16_publication_created.png" alt="Publication Pub_Table1" width="700"><br><em>Publication Pub_Table1</em></p>

<p align="center"><img src="screenshots/40_Step16_subscription_BD5.png" alt="Abonnement vers BD5" width="700"><br><em>Abonnement vers BD5</em></p>

<p align="center"><img src="screenshots/41_Step16_publisher_changes.png" alt="Modifications sur l'éditeur (SRV-AD, BD1)" width="600"><br><em>Modifications sur l'éditeur (SRV-AD, BD1)</em></p>

<p align="center"><img src="screenshots/42_Step16_subscriber_propagation.png" alt="Mêmes données sur l'abonné (portable, BD5)" width="600"><br><em>Mêmes données sur l'abonné (portable, BD5)</em></p>

<p align="center"><img src="screenshots/43_Final_VirtualBox_VMs.png" alt="VirtualBox : les machines virtuelles du projet" width="750"><br><em>VirtualBox : les machines virtuelles du projet</em></p>


## 🛠️ Problèmes rencontrés et solutions
| Problème | Cause | Solution |
|---|---|---|
| `job1` échoue : *OLE DB Service Components 0x8007007E* (Oracle) | Le service SQL Server Agent a gardé l'ancien `PATH` de son démarrage | `Restart-Service SQLSERVERAGENT` |
| Serveur lié Oracle : erreur **7302** | Le service SQL Server avait aussi l'ancien `PATH` | `Restart-Service MSSQLSERVER -Force`, puis démarrer l'Agent |
| Db2 dans SSIS : connexion refusée | Visual Studio non élevé : Db2 Windows refuse les administrateurs locaux filtrés | Lancer Visual Studio **en administrateur** |
| `INSERT` dans la vue : erreur **4451** | Vue distribuée modifiable = édition Enterprise ; serveurs en Standard Developer | Déclencheur `INSTEAD OF INSERT` |
| Snapshot Agent : *Access to the path ...\ReplData is denied* | `NT Service\SQLSERVERAGENT` sans droit d'écriture | `icacls ... /grant "NT Service\SQLSERVERAGENT:(OI)(CI)M"` puis relancer l'instantané |
| Portable hors domaine | Pas d'authentification Windows vers SRV-AD | Mode mixte + compte SQL `ssis_user` (lecture seule) |

## 📁 Structure du dépôt
```
.
├── README.md                 ← ce document
├── .gitignore
├── scripts/                  ← tous les scripts, un fichier par étape
│   ├── 02_active_directory.ps1
│   ├── 03-05_sql_login.sql
│   ├── 07_client_BD1_Table1.sql
│   ├── 08_oracle_Table2.sql
│   ├── 09_db2_Table3.txt
│   ├── 10a/10b/10c_...       (BD3, bd4, mode mixte)
│   ├── 11_ssis_vider_destinations.sql
│   ├── 12_job1.sql, 12_database_mail_test.sql
│   ├── 13_linked_servers.sql
│   ├── 14a_/14b_...          (Clients1, Clients2, vue, déclencheur)
│   ├── 15a_msdtc.ps1, 15b_transaction_distribuee.sql
│   └── 16a_ ... 16d_...      (réplication)
└── screenshots/              ← captures des machines et des SGBD
```

> 🔒 Les mots de passe sont remplacés par `<mot_de_passe>` dans tous les scripts. Le projet SSIS (`package1.dtsx`) n'est pas inclus : ses mots de passe sont chiffrés avec le niveau de protection `EncryptSensitiveWithPassword`.

---
<p align="center">Projet réalisé par <b>BAZZA Mohamed Amine</b> · FST Tanger · 2026</p>
