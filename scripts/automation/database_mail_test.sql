-- Execute sur : portable (SSMS)
-- Database Mail : profil profile1 (compte Gmail, mot de passe d'application Google)
-- et operateur AdminDBA sont crees via l'assistant SSMS (Management > Database Mail).
EXEC msdb.dbo.sp_send_dbmail @profile_name = N'profile1', @recipients = N'<adresse_e-mail>',
     @subject = N'Test Database Mail', @body = N'Database Mail fonctionne.';

SELECT TOP 3 send_request_date, recipients, subject, sent_status
FROM msdb.dbo.sysmail_allitems ORDER BY send_request_date DESC;     -- sent_status = sent
