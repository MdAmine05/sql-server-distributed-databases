# Execute sur : SRV-AD (PowerShell en administrateur)
# 1) SRV-AD doit retrouver le portable par son nom
Add-Content C:\Windows\System32\drivers\etc\hosts "192.168.56.1 HpVictus"

# 2) L'agent d'instantane doit pouvoir ecrire dans ReplData (sinon : "Access ... is denied")
icacls "C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\ReplData" /grant "NT Service\SQLSERVERAGENT:(OI)(CI)M"
