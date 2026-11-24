<h1 align="center">Plateforme de bases de données distribuées et hétérogènes</h1>
<p align="center"><b>SQL Server · Oracle · Db2 · PostgreSQL</b><br>
Intégration de données, fédération de requêtes, transactions distribuées et réplication</p>
<p align="center">
<img src="https://img.shields.io/badge/SQL%20Server-2025-CC2927?logo=microsoftsqlserver&logoColor=white" alt="SQL Server 2025">
<img src="https://img.shields.io/badge/Oracle-26ai%20Free-F80000?logo=oracle&logoColor=white" alt="Oracle 26ai Free">
<img src="https://img.shields.io/badge/Db2-12.1.5-052FAD?logo=ibm&logoColor=white" alt="Db2 12.1.5">
<img src="https://img.shields.io/badge/PostgreSQL-18-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL 18">
<img src="https://img.shields.io/badge/SSIS-Visual%20Studio%202026-5C2D91?logo=visualstudio&logoColor=white" alt="SSIS">
<img src="https://img.shields.io/badge/VirtualBox-7.2.22-183A61?logo=virtualbox&logoColor=white" alt="VirtualBox">
</p>

> **Auteur :** BAZZA Mohamed Amine

---

## 📚 Sommaire
1. [Contexte et objectifs](#-contexte-et-objectifs)
2. [Architecture](#-architecture)
3. [Stack technique](#-stack-technique)
4. [Réalisations](#-réalisations)
   - [Identité et contrôle d'accès](#1-identité-et-contrôle-daccès)
   - [Sources de données hétérogènes](#2-sources-de-données-hétérogènes)
   - [Intégration de données (ETL)](#3-intégration-de-données-etl-avec-ssis)
   - [Automatisation et supervision](#4-automatisation-et-supervision)
   - [Fédération de requêtes](#5-fédération-de-requêtes-serveurs-liés)
   - [Partitionnement horizontal](#6-partitionnement-horizontal-distribué)
   - [Transactions distribuées](#7-transactions-distribuées-msdtc)
   - [Réplication transactionnelle](#8-réplication-transactionnelle)
5. [Décisions techniques](#-décisions-techniques)
6. [Incidents et résolutions](#-incidents-et-résolutions)
7. [Limites et pistes d'amélioration](#-limites-et-pistes-damélioration)
8. [Structure du dépôt et déploiement](#-structure-du-dépôt-et-déploiement)

---

## 🎯 Contexte et objectifs
Dans la plupart des systèmes d'information, les données vivent dans **plusieurs SGBD de technologies différentes**. Ce projet met en place un environnement de référence qui répond aux besoins courants d'un tel paysage : centraliser les données, les interroger ensemble, les répartir sur plusieurs serveurs, garantir la cohérence des modifications multi-serveurs et les répliquer automatiquement.

| Besoin | Solution mise en œuvre | Pourquoi |
|---|---|---|
| Authentifier et contrôler l'accès de façon centralisée | **Active Directory** + logins Windows SQL Server | Une seule source d'identité, droits attribués par rôle |
| Consolider des données issues de sources hétérogènes | **SSIS** (ETL) | Chargement reproductible vers plusieurs cibles (SGBD et fichier) |
| Exécuter les chargements sans intervention et être alerté | **SQL Server Agent** + **Database Mail** | Exécution planifiée, notification à chaque fin de traitement |
| Interroger plusieurs serveurs dans une seule requête | **Serveurs liés** | Accès SQL unifié sans copie préalable des données |
| Répartir une grande table sur plusieurs serveurs | **Vue partitionnée distribuée** | Montée en charge horizontale, transparente pour les applications |
| Garantir la cohérence d'une modification touchant plusieurs serveurs | **MSDTC** (validation en deux phases) | Tout est validé partout, ou rien n'est modifié |
| Maintenir une copie à jour d'une table | **Réplication transactionnelle** | Propagation quasi temps réel des changements |

## 🏗️ Architecture
L'environnement complet est hébergé sur un poste de travail (**HpVictus**, Windows 11) avec VirtualBox. Les machines communiquent via un réseau privé *host-only* `192.168.56.0/24`.

```mermaid
flowchart LR
  subgraph P["💻 Poste hôte HpVictus : 192.168.56.1 (Windows 11)"]
    SS["SQL Server 2025<br/>BD3 · BD5 · Clients2"]
    SSIS["Visual Studio + SSIS<br/>package ETL"]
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

| Machine | IP | Rôle | Système |
|---|---|---|---|
| HpVictus (hôte) | 192.168.56.1 | SQL Server, Db2, PostgreSQL, Visual Studio / SSIS | Windows 11 |
| SRV-AD | 192.168.56.10 | Contrôleur de domaine + SQL Server | Windows Server 2025 |
| CLIENT-W10 | 192.168.56.20 | Poste client du domaine | Windows 10 (22H2) |
| ora-srv | 192.168.56.30 | Oracle Database Free | Oracle Linux 9.8 |

**Répartition des données**

| Source | SGBD | Machine | Destinations de l'ETL |
|---|---|---|---|
| `Table1` (base `BD1`) | SQL Server | SRV-AD | `BD3` (SQL Server), `bd4` (PostgreSQL), `Data1.txt` |
| `Table2` (schéma `AMINE`) | Oracle | ora-srv | idem |
| `Table3` (base `BD2`) | Db2 | hôte | idem |

> **L'hôte n'appartient pas au domaine.** L'authentification Windows vers SRV-AD n'est donc pas disponible depuis cette machine. Le mode mixte est activé sur SRV-AD et un compte SQL en lecture seule, `ssis_user`, est utilisé par SSIS et les serveurs liés (principe du moindre privilège).

## 🧰 Stack technique
| Composant | Version |
|---|---|
| VirtualBox | 7.2.22 (avec Extension Pack) |
| Windows Server | 2025, évaluation 180 jours (build 26100) |
| Windows 10 | 22H2 |
| Oracle Linux | 9.8 |
| SQL Server | 2025 Developer (Standard Developer) : 17.0.1000.7 sur SRV-AD, 17.0.1155.3 sur l'hôte |
| Visual Studio Community | 2026 + extension SSIS Projects |
| Oracle Database | Oracle AI Database 26ai Free (23.26.3) |
| Pilote Oracle pour SSIS | ODAC 19c (19.32) |
| Db2 | Community Edition 12.1.5 |
| PostgreSQL | 18.7 (+ pilote ODBC `psqlodbc`) |

---

## 🧩 Réalisations

### 1. Identité et contrôle d'accès
**Objectif.** Centraliser l'authentification et donner à chaque utilisateur uniquement les droits dont il a besoin.

**Pourquoi.** Un annuaire unique (Active Directory, Kerberos) évite de multiplier les comptes locaux. Un *login Windows* SQL Server relie le compte du domaine à l'instance, et le rôle `dbcreator` accorde la création de bases sans donner les droits d'administrateur.

**Mise en œuvre.** Domaine `bazza.local` sur SRV-AD (AD DS), utilisateur `amine`, login `BAZZA\amine` avec le rôle `dbcreator`. Le poste client Windows 10 rejoint le domaine en utilisant SRV-AD comme **serveur DNS** (condition nécessaire pour résoudre le domaine), puis `BD1` et `Table1` sont créées depuis ce client.

**Validation.** `whoami` renvoie `bazza\amine` sur le client ; `IS_SRVROLEMEMBER('dbcreator', ...)` renvoie `1`.

<p align="center"><img src="screenshots/identity-windows-server-manager.png" alt="Serveur Windows (Server Manager)" width="600"><br><em>Serveur Windows (Server Manager)</em></p>

<p align="center"><img src="screenshots/identity-ad-domain-user.png" alt="Domaine bazza.local et utilisateur du domaine" width="550"><br><em>Domaine bazza.local et utilisateur du domaine</em></p>

<details>
<summary>📄 <code>scripts/identity/active_directory.ps1</code></summary>

```powershell
# Execute sur : SRV-AD (PowerShell en administrateur)
# Creer le domaine bazza.local puis l'utilisateur amine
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
<summary>📄 <code>scripts/identity/sql_server_logins.sql</code></summary>

```sql
-- Execute sur : SRV-AD (SSMS)
-- Acces a SQL Server et droit de creer des bases
CREATE LOGIN [BAZZA\amine] FROM WINDOWS;
ALTER SERVER ROLE dbcreator ADD MEMBER [BAZZA\amine];

-- Verification
SELECT name, type_desc FROM sys.server_principals WHERE name = N'BAZZA\amine';
SELECT IS_SRVROLEMEMBER('dbcreator', N'BAZZA\amine');   -- 1
```

</details>

<p align="center"><img src="screenshots/identity-sql-login-dbcreator.png" alt="Login Windows avec le rôle dbcreator sur SRV-AD" width="700"><br><em>Login Windows avec le rôle dbcreator sur SRV-AD</em></p>

<p align="center"><img src="screenshots/identity-client-domain-join.png" alt="Poste client intégré au domaine (whoami : bazza\amine)" width="700"><br><em>Poste client intégré au domaine (whoami : bazza\amine)</em></p>


### 2. Sources de données hétérogènes
**Objectif.** Disposer de trois sources sur trois technologies différentes.

**Pourquoi.** Un paysage réel mélange les SGBD. Chaque source a son pilote et ses particularités (OLE DB pour Oracle, ODBC pour Db2 et PostgreSQL), ce qui valide l'intégration dans des conditions réalistes.

**Mise en œuvre.**
- `Table1` : SQL Server, base `BD1` sur SRV-AD (créée depuis le client du domaine).
- `Table2` : Oracle Free sur Oracle Linux (port 1521 ouvert, service `FREEPDB1`), utilisateur `amine` avec quota sur `USERS`.
- `Table3` : Db2 sur l'hôte, base `BD2`.

**Validation.** `SELECT * FROM ...` sur chaque source (3 lignes chacune).

<details>
<summary>📄 <code>scripts/sources/sqlserver_bd1_table1.sql</code></summary>

```sql
-- Execute sur : CLIENT-W10 (SSMS, connecte a SRV-AD, compte BAZZA\amine)
-- Base BD1 et table Table1
CREATE DATABASE BD1;
GO
USE BD1;
CREATE TABLE Table1 (id INT PRIMARY KEY, nom VARCHAR(20));
INSERT INTO Table1 VALUES (1,'Alice'),(2,'Bob'),(3,'Chris');
SELECT * FROM Table1;
```

</details>

<p align="center"><img src="screenshots/sources-sqlserver-bd1-table1.png" alt="Table1 sur SQL Server (BD1)" width="700"><br><em>Table1 sur SQL Server (BD1)</em></p>

<details>
<summary>📄 <code>scripts/sources/oracle_table2.sql</code></summary>

```sql
-- Execute sur : VM Oracle (PuTTY -> su - oracle -> sqlplus / as sysdba, puis ALTER SESSION SET CONTAINER = FREEPDB1)
-- Utilisateur amine et table Table2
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

<p align="center"><img src="screenshots/sources-oracle-table2.png" alt="Table2 sur Oracle" width="650"><br><em>Table2 sur Oracle</em></p>

<details>
<summary>📄 <code>scripts/sources/db2_table3.txt</code></summary>

```text
Execute dans : fenetre "DB2 CLP" (Db2 Command Window - Administrator) sur le portable
Base BD2 et table Table3

db2 create database BD2
db2 connect to BD2
db2 "create table Table3 (num int, lib varchar(20))"
db2 "insert into Table3 values (1,'Livre'),(2,'Stylo'),(3,'Cahier')"
db2 "grant select on table amine.Table3 to user db2admin"
db2 "select * from Table3"
```

</details>

<p align="center"><img src="screenshots/sources-db2-table3.png" alt="Table3 sur Db2 (BD2)" width="650"><br><em>Table3 sur Db2 (BD2)</em></p>


### 3. Intégration de données (ETL) avec SSIS
**Objectif.** Charger les trois sources vers trois cibles : une base SQL Server (`BD3`), une base PostgreSQL (`bd4`) et un fichier plat (`Data1.txt`).

**Pourquoi.** SSIS sépare l'**orchestration** (Control Flow : ordre et conditions d'exécution des tâches) du **mouvement de données** (Data Flow : source → transformation → destinations). Un composant *Multicast* envoie le même flux à plusieurs destinations en une seule lecture de la source.

**Mise en œuvre.**
```
Vider BD3 → Vider BD4 → DFT Table1 → DFT Table2 → DFT Table3
```
Dans chaque Data Flow : **source → (Data Conversion pour Oracle et Db2) → Multicast → 3 destinations** (OLE DB `BD3`, ODBC `bd4`, fichier plat).
- **Idempotence :** deux tâches `TRUNCATE` vident les cibles avant chaque chargement, ce qui permet de relancer le package sans créer de doublons.
- **Contraintes de précédence vertes :** une tâche ne démarre que si la précédente a réussi.
- **Fichier plat :** la première destination écrase le fichier, les suivantes ajoutent. Résultat : 9 lignes, deux colonnes.
- **Sécurité :** niveau de protection `EncryptSensitiveWithPassword` pour les mots de passe du projet.
- **Connectivité :** source SQL Server en authentification SQL (`ssis_user`) car l'hôte est hors domaine ; Oracle par OLE DB avec l'alias `ORCL_VM` ; Db2 et PostgreSQL par ODBC. Visual Studio doit être lancé **en administrateur** pour la connexion Db2.

**Validation.** Après deux exécutions successives, chaque cible contient exactement 3 lignes par table source.

<details>
<summary>📄 <code>scripts/destinations/sqlserver_bd3.sql</code></summary>

```sql
-- Execute sur : portable HpVictus (SSMS)
-- Base BD3 avec une table de destination par table source
CREATE DATABASE BD3;
GO
USE BD3;
CREATE TABLE Table1_SQLServer (id  INT PRIMARY KEY, nom     VARCHAR(20));
CREATE TABLE Table2_Oracle    (ref INT PRIMARY KEY, article VARCHAR(20));
CREATE TABLE Table3_Db2       (num INT PRIMARY KEY, lib     VARCHAR(20));
```

</details>

<details>
<summary>📄 <code>scripts/destinations/postgres_bd4.sql</code></summary>

```sql
-- Execute dans : psql (SQL Shell) sur le portable
-- Base bd4 avec une table de destination par table source
CREATE DATABASE bd4;
\c bd4
CREATE TABLE table1_sqlserver (id  INT PRIMARY KEY, nom     VARCHAR(20));
CREATE TABLE table2_oracle    (ref INT PRIMARY KEY, article VARCHAR(20));
CREATE TABLE table3_db2       (num INT PRIMARY KEY, lib     VARCHAR(20));
```

</details>

<details>
<summary>📄 <code>scripts/destinations/sqlserver_mixed_mode.sql</code></summary>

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

<details>
<summary>📄 <code>scripts/etl/truncate_destinations.sql</code></summary>

```sql
-- Taches "Execute SQL" placées AVANT les flux de donnees de package1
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

<p align="center"><img src="screenshots/destinations-sqlserver-services.png" alt="Services SQL Server, Agent et SSIS sur l'hôte" width="700"><br><em>Services SQL Server, Agent et SSIS sur l'hôte</em></p>

<p align="center"><img src="screenshots/etl-control-flow.png" alt="Control Flow : vidage des cibles puis trois flux de données" width="750"><br><em>Control Flow : vidage des cibles puis trois flux de données</em></p>

<p align="center"><img src="screenshots/etl-data-flow-table2.png" alt="Data Flow de Table2 : conversion, Multicast, trois destinations" width="650"><br><em>Data Flow de Table2 : conversion, Multicast, trois destinations</em></p>

<p align="center"><img src="screenshots/etl-results-two-runs.png" alt="Résultat après deux exécutions : 3 lignes par table, aucun doublon" width="750"><br><em>Résultat après deux exécutions : 3 lignes par table, aucun doublon</em></p>


### 4. Automatisation et supervision
**Objectif.** Exécuter le package ETL automatiquement et être prévenu par e-mail à chaque exécution.

**Pourquoi.** **SQL Server Agent** est le planificateur natif : il exécute un package SSIS comme étape de job, sans machine ni session ouverte. **Database Mail** envoie les notifications et un **opérateur** (`AdminDBA`) désigne le destinataire, ce qui évite de surveiller les jobs à la main.

**Mise en œuvre.** `job1` lance le package (étape de type SSIS, `/DECRYPT` pour le mot de passe du projet), planifié **toutes les heures**. Il a d'abord été validé avec un planning **toutes les 10 secondes**. Profil Database Mail `profile1` (compte Gmail avec mot de passe d'application) et notification à l'opérateur `AdminDBA` à la fin du job.

**Validation.** Historique du job en succès (`run_status = 1`) et e-mail reçu à chaque exécution.

> Pendant le test à 10 s, une exécution dure environ 10 s et l'Agent ne relance pas un job déjà en cours : en pratique, une exécution a lieu environ toutes les 20 s.

<details>
<summary>📄 <code>scripts/automation/job_etl.sql</code></summary>

```sql
-- Execute sur : portable (SSMS)
-- Job1 lance package1, envoie un mail a l'operateur AdminDBA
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
<summary>📄 <code>scripts/automation/database_mail_test.sql</code></summary>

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

<p align="center"><img src="screenshots/automation-job-success.png" alt="Exécution du job : succès" width="700"><br><em>Exécution du job : succès</em></p>

<p align="center"><img src="screenshots/automation-schedule-10s-test.png" alt="Planning de validation : toutes les 10 secondes" width="700"><br><em>Planning de validation : toutes les 10 secondes</em></p>

<p align="center"><img src="screenshots/automation-email-notification.png" alt="Notification e-mail reçue à la fin du job" width="600"><br><em>Notification e-mail reçue à la fin du job</em></p>

<p align="center"><img src="screenshots/automation-schedule-hourly.png" alt="Planning définitif : toutes les heures" width="700"><br><em>Planning définitif : toutes les heures</em></p>


### 5. Fédération de requêtes (serveurs liés)
**Objectif.** Interroger SQL Server et Oracle dans une seule requête, sans copier les données.

**Pourquoi.** Un **serveur lié** expose un SGBD distant comme s'il était local. Deux modes d'accès existent : le nom en **quatre parties** (`serveur.base.schéma.table`, l'optimiseur SQL Server décide où exécuter chaque partie) et `OPENQUERY` (la requête complète est exécutée côté distant, utile pour filtrer à la source).

**Mise en œuvre.** `SRV_AD` (SQL Server de SRV-AD, fournisseur MSOLEDBSQL, compte `ssis_user`) et `ORA_VM` (Oracle, fournisseur OraOLEDB.Oracle, alias `ORCL_VM`). Requêtes directes sur `Table1` et `Table2`, puis **requête combinée** (jointure entre les deux SGBD).

**Validation.** Les deux tables sont lisibles depuis l'hôte, et la jointure renvoie les lignes attendues.

<details>
<summary>📄 <code>scripts/federation/linked_servers.sql</code></summary>

```sql
-- Execute sur : portable (SSMS)
-- Deux serveurs lies, requetes directes et requete combinee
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

<p align="center"><img src="screenshots/federation-linked-server-srv-ad.png" alt="Interrogation de Table1 via SRV_AD" width="700"><br><em>Interrogation de Table1 via SRV_AD</em></p>

<p align="center"><img src="screenshots/federation-linked-server-oracle.png" alt="Interrogation de Table2 via ORA_VM" width="700"><br><em>Interrogation de Table2 via ORA_VM</em></p>

<p align="center"><img src="screenshots/federation-combined-query.png" alt="Requête combinée SQL Server / Oracle" width="700"><br><em>Requête combinée SQL Server / Oracle</em></p>


### 6. Partitionnement horizontal distribué
**Objectif.** Répartir les lignes d'une même table logique sur deux serveurs.

**Pourquoi.** Le partitionnement horizontal répartit la charge et le volume. Une contrainte `CHECK` définit la plage de chaque partition ; une vue `UNION ALL` (`VueClients`) reconstitue la table complète pour les applications, qui n'ont pas à connaître la répartition.

**Mise en œuvre.** `Clients1` (`IdClient` 1 à 1000) sur SRV-AD, `Clients2` (1001 à 2000) sur l'hôte, vue `VueClients` sur l'hôte. Le plan d'exécution montre que seule la partition concernée est interrogée lorsque le filtre porte sur la clé de partition.

**Limite et contournement.** Une vue partitionnée distribuée n'est **modifiable directement qu'avec les fonctions de l'édition Enterprise**. Les deux serveurs étant en **Standard Developer**, un `INSERT` dans la vue produit l'**erreur 4451**. Un déclencheur `INSTEAD OF INSERT` assure donc le routage : chaque ligne part vers la bonne table selon son identifiant, et les identifiants hors plage sont refusés (`THROW 50010`). Le comportement vu de l'utilisateur est identique ; le routage est assuré par le code et non par le moteur.

**Validation.** `SELECT` sur la vue (lignes des deux serveurs) et insertions via la vue : chaque ligne arrive dans la table correspondant à son identifiant.

<details>
<summary>📄 <code>scripts/partitioning/clients_partition1_srvad.sql</code></summary>

```sql
-- Execute sur : SRV-AD (SSMS), base BD1
-- Partition 1 (identifiants 1 a 1000)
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
<summary>📄 <code>scripts/partitioning/clients_partition2_and_view.sql</code></summary>

```sql
-- Execute sur : portable (SSMS), base BD3
-- Partition 2 (1001 a 2000), vue distribuee et insertion a travers la vue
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

<p align="center"><img src="screenshots/partitioning-view-select.png" alt="Lecture de VueClients" width="700"><br><em>Lecture de VueClients</em></p>

<p align="center"><img src="screenshots/partitioning-edition-standard.png" alt="Édition des deux serveurs : Standard Developer" width="700"><br><em>Édition des deux serveurs : Standard Developer</em></p>

<p align="center"><img src="screenshots/partitioning-insert-via-view.png" alt="Insertion via la vue : chaque ligne arrive dans la bonne table" width="750"><br><em>Insertion via la vue : chaque ligne arrive dans la bonne table</em></p>


### 7. Transactions distribuées (MSDTC)
**Objectif.** Modifier deux serveurs dans une même transaction : tout est validé, ou rien.

**Pourquoi.** Une transaction locale ne protège qu'un serveur. **MSDTC** (Distributed Transaction Coordinator) applique la **validation en deux phases** : chaque serveur confirme d'abord qu'il est prêt, puis le coordinateur ordonne la validation ou l'annulation partout. C'est ce qui garantit l'atomicité entre serveurs.

**Mise en œuvre.** MSDTC configuré sur l'hôte et sur SRV-AD (accès réseau DTC et règles de pare-feu), puis `BEGIN DISTRIBUTED TRANSACTION` avec `SET XACT_ABORT ON`.

**Validation.**
- **Cas nominal :** insertions sur SRV-AD et sur l'hôte, validées ensemble.
- **Cas d'erreur :** une clé primaire en double volontaire fait échouer la transaction : **aucune** des insertions n'existe, ni sur SRV-AD ni sur l'hôte.

<details>
<summary>📄 <code>scripts/transactions/msdtc_setup.ps1</code></summary>

```powershell
# Execute sur : portable ET SRV-AD (PowerShell en administrateur)
# Configurer MSDTC (acces reseau DTC + pare-feu)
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
<summary>📄 <code>scripts/transactions/distributed_transaction.sql</code></summary>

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

<p align="center"><img src="screenshots/transactions-commit.png" alt="Cas nominal : validation sur les deux serveurs" width="700"><br><em>Cas nominal : validation sur les deux serveurs</em></p>

<p align="center"><img src="screenshots/transactions-rollback.png" alt="Cas d'erreur : annulation sur les deux serveurs" width="700"><br><em>Cas d'erreur : annulation sur les deux serveurs</em></p>


### 8. Réplication transactionnelle
**Objectif.** Maintenir sur l'hôte une copie à jour de `Table1` (SRV-AD).

**Pourquoi.** La réplication copie automatiquement les données d'un serveur à un autre. En mode **transactionnel**, un **snapshot** initial est suivi de l'envoi des seuls changements (`INSERT`, `UPDATE`, `DELETE`) presque en temps réel, ce qui limite le trafic et le délai par rapport à une réplication par instantanés répétés. Trois rôles : **éditeur** (la source), **distributeur** (qui transmet) et **abonné** (la copie). Trois agents travaillent : instantané, lecture du journal, distribution. Une clé primaire est obligatoire sur l'article répliqué.

**Mise en œuvre.** Éditeur et distributeur : `BD1` sur SRV-AD, publication `Pub_Table1` (article `Table1`). Abonné : `BD5` sur l'hôte, abonnement *push* avec le compte `repl_user`. Le dossier `ReplData` a nécessité un droit d'écriture pour le compte de l'Agent.

**Validation.** Une insertion et une modification effectuées sur SRV-AD apparaissent dans `BD5` en quelques secondes.

<details>
<summary>📄 <code>scripts/replication/subscriber_prepare.sql</code></summary>

```sql
-- Execute sur : portable (SSMS)
-- Base d'abonne BD5 et compte pour l'agent de distribution
CREATE DATABASE BD5;
GO
CREATE LOGIN repl_user WITH PASSWORD = '<mot_de_passe>', CHECK_POLICY = OFF;
USE BD5;
CREATE USER repl_user FOR LOGIN repl_user;
ALTER ROLE db_owner ADD MEMBER repl_user;
```

</details>

<details>
<summary>📄 <code>scripts/replication/publisher_prepare.ps1</code></summary>

```powershell
# Execute sur : SRV-AD (PowerShell en administrateur)
# 1) SRV-AD doit retrouver le portable par son nom
Add-Content C:\Windows\System32\drivers\etc\hosts "192.168.56.1 HpVictus"

# 2) L'agent d'instantane doit pouvoir ecrire dans ReplData (sinon : "Access ... is denied")
icacls "C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\ReplData" /grant "NT Service\SQLSERVERAGENT:(OI)(CI)M"
```

</details>

<details>
<summary>📄 <code>scripts/replication/transactional_replication.sql</code></summary>

```sql
-- Execute sur : SRV-AD (SSMS)
-- Replication transactionnelle de Table1 (BD1, editeur) vers BD5 (portable, abonne)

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
<summary>📄 <code>scripts/replication/replication_test.sql</code></summary>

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

<p align="center"><img src="screenshots/replication-distributor.png" alt="Distributeur configuré" width="700"><br><em>Distributeur configuré</em></p>

<p align="center"><img src="screenshots/replication-publication.png" alt="Publication Pub_Table1" width="700"><br><em>Publication Pub_Table1</em></p>

<p align="center"><img src="screenshots/replication-subscription.png" alt="Abonnement vers BD5" width="700"><br><em>Abonnement vers BD5</em></p>

<p align="center"><img src="screenshots/replication-publisher-changes.png" alt="Modifications sur l'éditeur (SRV-AD, BD1)" width="600"><br><em>Modifications sur l'éditeur (SRV-AD, BD1)</em></p>

<p align="center"><img src="screenshots/replication-subscriber-propagation.png" alt="Données identiques sur l'abonné (hôte, BD5)" width="600"><br><em>Données identiques sur l'abonné (hôte, BD5)</em></p>

<p align="center"><img src="screenshots/infrastructure-virtualbox-vms.png" alt="Machines virtuelles de l'environnement" width="750"><br><em>Machines virtuelles de l'environnement</em></p>


---

## 🧭 Décisions techniques
| Décision | Alternatives écartées | Raison |
|---|---|---|
| Mode mixte + compte SQL `ssis_user` en lecture seule | Intégrer l'hôte au domaine | L'hôte est un poste de travail personnel ; un compte dédié et limité à la lecture réduit la surface d'exposition |
| Idempotence de l'ETL par `TRUNCATE` avant chargement | Détection des doublons à l'insertion | Plus simple et plus rapide pour des volumes modestes ; relance sans risque |
| `Multicast` dans le Data Flow | Une lecture de la source par destination | Une seule lecture de la source pour trois destinations |
| Déclencheur `INSTEAD OF INSERT` sur la vue distribuée | Passer en édition Enterprise | Fonctionne en Standard Developer ; routage explicite et contrôle des plages |
| Réplication **transactionnelle** | Réplication par instantanés | Seuls les changements circulent, avec un délai de quelques secondes |
| Abonnement *push* avec compte dédié `repl_user` | Compte administrateur | Droits limités à l'agent de distribution |
| `EncryptSensitiveWithPassword` sur le package | Stockage en clair des mots de passe | Aucun secret lisible dans le fichier `.dtsx` |

## 🛠️ Incidents et résolutions
| Symptôme | Cause | Résolution |
|---|---|---|
| Job : *OLE DB Service Components 0x8007007E* (Oracle) | Le service SQL Server Agent a gardé l'ancien `PATH` de son démarrage | `Restart-Service SQLSERVERAGENT` |
| Serveur lié Oracle : erreur **7302** | Le service SQL Server avait aussi l'ancien `PATH` | `Restart-Service MSSQLSERVER -Force`, puis démarrer l'Agent |
| Db2 dans SSIS : connexion refusée | Visual Studio non élevé : Db2 Windows refuse les administrateurs locaux filtrés | Lancer Visual Studio **en administrateur** |
| `INSERT` dans la vue : erreur **4451** | Vue distribuée modifiable = fonctions Enterprise ; serveurs en Standard Developer | Déclencheur `INSTEAD OF INSERT` |
| Snapshot Agent : *Access to the path ...\ReplData is denied* | `NT Service\SQLSERVERAGENT` sans droit d'écriture | `icacls ... /grant "NT Service\SQLSERVERAGENT:(OI)(CI)M"` puis relancer l'instantané |
| Hôte hors domaine : pas d'authentification Windows | Pas d'appartenance au domaine | Mode mixte + `ssis_user` (lecture seule) |
| `CM_Db2` hors ligne dans SSIS | Visual Studio non élevé / mode *Work Offline* actif | Relancer en administrateur et décocher *Work Offline* |

## 🚧 Limites et pistes d'amélioration
- **Édition.** Les serveurs sont en *Standard Developer* (usage non productif). En production, l'édition Enterprise permettrait la vue partitionnée distribuée modifiable nativement, sans déclencheur.
- **Comptes de service.** Utiliser des comptes de service gérés (gMSA) pour SQL Server, l'Agent et la réplication plutôt que des comptes nominatifs.
- **Secrets.** Remplacer les mots de passe dans les scripts par un coffre-fort de secrets et stocker les paramètres du package hors du `.dtsx` (variables d'environnement ou catalogue SSIS).
- **Supervision.** Ajouter des alertes sur l'échec du job et des agents de réplication, en plus de la notification de fin.
- **Déploiement.** Passer par le catalogue SSIS (`SSISDB`) et un pipeline CI/CD plutôt qu'un package lancé depuis un fichier.
- **Transport sécurisé.** Chiffrer les connexions (TLS) entre les serveurs liés, la réplication et les clients.
- **Haute disponibilité.** Ajouter Always On ou la journalisation pour réduire le risque de point unique de défaillance.

## 📁 Structure du dépôt et déploiement
```
.
├── README.md
├── .gitignore
├── scripts/
│   ├── identity/        active_directory.ps1, sql_server_logins.sql
│   ├── sources/         sqlserver_bd1_table1.sql, oracle_table2.sql, db2_table3.txt
│   ├── destinations/    sqlserver_bd3.sql, postgres_bd4.sql, sqlserver_mixed_mode.sql
│   ├── etl/             truncate_destinations.sql
│   ├── automation/      job_etl.sql, database_mail_test.sql
│   ├── federation/      linked_servers.sql
│   ├── partitioning/    clients_partition1_srvad.sql, clients_partition2_and_view.sql
│   ├── transactions/    msdtc_setup.ps1, distributed_transaction.sql
│   └── replication/     subscriber_prepare.sql, publisher_prepare.ps1,
│                        transactional_replication.sql, replication_test.sql
└── screenshots/         captures de validation (préfixées par composant)
```

**Ordre de déploiement recommandé.** Les composants dépendent les uns des autres :
`identity` → `sources` → `destinations` → `etl` → `automation` → `federation` → `partitioning` → `transactions` → `replication`.

**Prérequis.** VirtualBox avec réseau host-only `192.168.56.0/24`, les versions de la section [Stack technique](#-stack-technique), et les ports ouverts entre machines (SQL Server 1433, Oracle 1521, MSDTC, réplication).

> 🔒 Les mots de passe sont remplacés par `<mot_de_passe>` dans tous les scripts. Le projet SSIS (`package1.dtsx`) n'est pas inclus : ses mots de passe sont chiffrés (`EncryptSensitiveWithPassword`).
