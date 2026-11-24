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
