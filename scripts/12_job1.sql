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
