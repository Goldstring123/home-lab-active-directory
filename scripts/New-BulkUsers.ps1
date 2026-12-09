<#
.SYNOPSIS
    Creates new Active Directory users from a CSV file.

.DESCRIPTION
    For each row in the CSV (FirstName, LastName, Department), this script:
      - builds the username the same way as the existing lab users
        (first initial + last name, lowercase, e.g. Maria Lopez -> mlopez)
      - creates the account in the matching OU (Sales, IT, or HR)
      - adds it to the matching security group (GG-Sales, GG-IT, or GG-HR)
      - sets a temporary password that must be changed at first logon
    Rows with missing data, an unknown department, or a username that is
    already taken are skipped. A summary is printed at the end.

.NOTES
    Lab: lab.local. Run on DC01 in PowerShell as Administrator.
    The temporary password is typed at the prompt. It is never stored in
    the CSV file or in this script.

.EXAMPLE
    .\New-BulkUsers.ps1
    .\New-BulkUsers.ps1 -CsvPath "C:\Scripts\other-file.csv"
#>

param(
    [string]$CsvPath = "C:\Scripts\new-users.csv"
)

Import-Module ActiveDirectory

# --- Lab settings ------------------------------------------------------------
$domainRoot       = "DC=lab,DC=local"
$upnSuffix        = "lab.local"
$validDepartments = @("Sales", "IT", "HR")

# --- Step 1: Read the CSV file -----------------------------------------------
if (-not (Test-Path -Path $CsvPath)) {
    Write-Host "CSV file not found: $CsvPath" -ForegroundColor Red
    exit
}
$rows = @(Import-Csv -Path $CsvPath)
Write-Host "Found $($rows.Count) row(s) in $CsvPath" -ForegroundColor Cyan

# --- Step 2: Ask for the temporary password ----------------------------------
$tempPassword = Read-Host "Temporary password for the new users (10+ characters, upper and lower case, a number, a symbol)" -AsSecureString
if ($tempPassword.Length -lt 10) {
    Write-Host "That password is shorter than 10 characters, so the domain policy would reject it. No accounts were created." -ForegroundColor Red
    exit
}

$created = 0
$skipped = 0
$failed  = 0

# --- Step 3: Create each user ------------------------------------------------
foreach ($row in $rows) {

    # 3a. Skip rows with a missing first name, last name, or department
    if ([string]::IsNullOrWhiteSpace($row.FirstName) -or
        [string]::IsNullOrWhiteSpace($row.LastName)  -or
        [string]::IsNullOrWhiteSpace($row.Department)) {
        Write-Host "SKIPPED: a row is missing a first name, last name, or department." -ForegroundColor Yellow
        $skipped++
        continue
    }

    $first = $row.FirstName.Trim()
    $last  = $row.LastName.Trim()

    # 3b. The department must be Sales, IT, or HR (any capitalization)
    $dept = $validDepartments | Where-Object { $_ -eq $row.Department.Trim() }
    if (-not $dept) {
        Write-Host "SKIPPED: $first $last - unknown department '$($row.Department)'. Use Sales, IT, or HR." -ForegroundColor Yellow
        $skipped++
        continue
    }

    # 3c. Build the names: first initial + last name, letters only, lowercase
    $sam    = (($first.Substring(0,1) + $last) -replace '[^a-zA-Z]', '').ToLower()
    $upn    = "$sam@$upnSuffix"
    $ouPath = "OU=$dept,$domainRoot"
    $group  = "GG-$dept"

    # 3d. Skip if the username is already taken
    if (Get-ADUser -Filter "SamAccountName -eq '$sam'") {
        Write-Host "SKIPPED: $first $last - username '$sam' already exists. Create this one by hand with a different username." -ForegroundColor Yellow
        $skipped++
        continue
    }

    # 3e. Create the account, then add it to the department group
    $newUserSettings = @{
        Name                  = "$first $last"
        GivenName             = $first
        Surname               = $last
        DisplayName           = "$first $last"
        SamAccountName        = $sam
        UserPrincipalName     = $upn
        Department            = $dept
        Path                  = $ouPath
        AccountPassword       = $tempPassword
        ChangePasswordAtLogon = $true
        Enabled               = $true
    }

    try {
        New-ADUser @newUserSettings -ErrorAction Stop
        Add-ADGroupMember -Identity $group -Members $sam -ErrorAction Stop

        Write-Host "CREATED: $sam ($first $last) in $ouPath, added to $group" -ForegroundColor Green
        $created++
    }
    catch {
        Write-Host "FAILED: $first $last ($sam) - $($_.Exception.Message)" -ForegroundColor Red
        if (Get-ADUser -Filter "SamAccountName -eq '$sam'") {
            Write-Host "  Note: '$sam' exists but setup did not finish. Delete it in Active Directory Users and Computers, fix the problem, and run the script again." -ForegroundColor Yellow
        }
        $failed++
    }
}

# --- Step 4: Summary ---------------------------------------------------------
Write-Host ""
Write-Host "Done. Created: $created   Skipped: $skipped   Failed: $failed" -ForegroundColor Cyan 
