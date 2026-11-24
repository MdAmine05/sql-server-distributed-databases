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
