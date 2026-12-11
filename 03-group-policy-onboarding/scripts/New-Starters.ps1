<#
.SYNOPSIS
    Joiner process: bulk-creates new starters from an HR CSV file.
.DESCRIPTION
    For each row: builds a firstname.lastname logon name, creates the account in the
    department OU, sets a temporary password that must be changed at first logon,
    and adds the user to SG-<Department> and SG-All_staff.
    Existing accounts are skipped. Any failure is caught and reported, so the
    output never claims success for an account that was not fully created.
.EXAMPLE
    .\New-Starters.ps1 -CsvPath C:\Scripts\new-starters.csv
.NOTES
    Lab: liffeylogistics.local (fictional). Run on a domain controller or a PC with RSAT.
#>
param(
    [Parameter(Mandatory)] [string] $CsvPath,
    [string] $Domain = "liffeylogistics.local",
    [string] $StaffOU = "OU=Staff,DC=liffeylogistics,DC=local"
)

Import-Module ActiveDirectory
$TempPass = Read-Host "Temporary password for new starters" -AsSecureString
$Results  = @()

Import-Csv $CsvPath | ForEach-Object {
    $Sam = ("$($_.FirstName).$($_.LastName)").ToLower() -replace "[^a-z.]", ""
    $OU  = "OU=$($_.Department),$StaffOU"

    if (Get-ADUser -Filter "SamAccountName -eq '$Sam'") {
        Write-Host "SKIPPED: $Sam already exists" -ForegroundColor Yellow
        $Results += [pscustomobject]@{ User = $Sam; Result = "Skipped (exists)" }
        return
    }

    try {
        New-ADUser -Name "$($_.FirstName) $($_.LastName)" `
            -GivenName $_.FirstName -Surname $_.LastName `
            -SamAccountName $Sam -UserPrincipalName "$Sam@$Domain" `
            -Department $_.Department -Title $_.JobTitle `
            -Path $OU -AccountPassword $TempPass `
            -ChangePasswordAtLogon $true -Enabled $true -ErrorAction Stop

        Add-ADGroupMember -Identity "SG-$($_.Department)" -Members $Sam -ErrorAction Stop
        Add-ADGroupMember -Identity "SG-All_staff"        -Members $Sam -ErrorAction Stop

        Write-Host "CREATED: $Sam in $($_.Department)" -ForegroundColor Green
        $Results += [pscustomobject]@{ User = $Sam; Result = "Created" }
    }
    catch {
        Write-Host "FAILED: $Sam - $($_.Exception.Message)" -ForegroundColor Red
        $Results += [pscustomobject]@{ User = $Sam; Result = "FAILED: $($_.Exception.Message)" }
    }
}

$Results | Format-Table -AutoSize
