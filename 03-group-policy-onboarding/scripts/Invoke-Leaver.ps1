<#
.SYNOPSIS
    Leaver process: disables a departing user and removes their access the same day.
.DESCRIPTION
    Disables (does not delete) the account, removes all group memberships except
    Domain Users, records the date and ticket number in the description, and moves
    the account to the Leavers OU for the retention period.
.EXAMPLE
    .\Invoke-Leaver.ps1 -User liam.nolan -Ticket LL-1001
#>
param(
    [Parameter(Mandatory)] [string] $User,
    [Parameter(Mandatory)] [string] $Ticket,
    [string] $LeaversOU = "OU=Leavers,DC=liffeylogistics,DC=local"
)

Import-Module ActiveDirectory
try {
    Disable-ADAccount -Identity $User -ErrorAction Stop
    (Get-ADUser $User -Properties MemberOf).MemberOf | ForEach-Object {
        Remove-ADGroupMember -Identity $_ -Members $User -Confirm:$false -ErrorAction Stop
    }
    Set-ADUser $User -Description "Leaver - disabled $(Get-Date -Format 'dd/MM/yyyy') - ticket $Ticket" -ErrorAction Stop
    Move-ADObject -Identity (Get-ADUser $User).DistinguishedName -TargetPath $LeaversOU -ErrorAction Stop
    Write-Host "OFFBOARDED: $User ($Ticket)" -ForegroundColor Green
}
catch {
    Write-Host "FAILED: $User - $($_.Exception.Message)" -ForegroundColor Red
}

Get-ADUser $User -Properties Description, MemberOf |
    Select-Object Name, Enabled, Description, DistinguishedName, MemberOf
