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
