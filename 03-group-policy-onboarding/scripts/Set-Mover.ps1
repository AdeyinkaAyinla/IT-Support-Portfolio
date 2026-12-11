<#
.SYNOPSIS
    Mover process: moves a user to a new department and swaps their access.
.DESCRIPTION
    Moves the account to the new department OU, removes the old SG-<Department>
    group, adds the new one, and updates Department and Title. Removing the old
    group prevents "access creep".
.EXAMPLE
    .\Set-Mover.ps1 -User declan.moran -From Sales -To Operations -Title "Operations Coordinator"
#>
param(
    [Parameter(Mandatory)] [string] $User,
    [Parameter(Mandatory)] [string] $From,
    [Parameter(Mandatory)] [string] $To,
    [string] $Title,
    [string] $StaffOU = "OU=Staff,DC=liffeylogistics,DC=local"
)

Import-Module ActiveDirectory
try {
    $u = Get-ADUser $User -ErrorAction Stop
    Move-ADObject -Identity $u.DistinguishedName -TargetPath "OU=$To,$StaffOU" -ErrorAction Stop
    Remove-ADGroupMember -Identity "SG-$From" -Members $User -Confirm:$false -ErrorAction Stop
    Add-ADGroupMember    -Identity "SG-$To"   -Members $User -ErrorAction Stop
    $params = @{ Department = $To }
    if ($Title) { $params.Title = $Title }
    Set-ADUser $User @params -ErrorAction Stop
    Write-Host "MOVED: $User from $From to $To" -ForegroundColor Green
}
catch {
    Write-Host "FAILED: $User - $($_.Exception.Message)" -ForegroundColor Red
}

Get-ADUser $User -Properties Department, Title, MemberOf |
    Select-Object Name, Department, Title, DistinguishedName,
        @{ n = "Groups"; e = { ($_.MemberOf | ForEach-Object { ($_ -split ',')[0] -replace 'CN=' }) -join ', ' } }
