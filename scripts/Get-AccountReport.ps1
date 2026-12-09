<#
.SYNOPSIS
    Reports on locked-out users and users who have not logged on recently,
    and exports the results to a CSV file.

.DESCRIPTION
    Checks every user in lab.local and flags accounts that are:
      - locked out right now
      - enabled but inactive for 30+ days (default): their last logon is
        older than 30 days, or they were created 30+ days ago and have
        never logged on
    Disabled accounts are not flagged as inactive (offboarding already
    handled them). Results are shown on screen and saved to a
    time-stamped CSV file.

.NOTES
    Lab: lab.local. Run on DC01 in PowerShell as Administrator.
    "Last logon" comes from the LastLogonDate attribute, which Active
    Directory only refreshes every 9-14 days. That is accurate enough for
    a 30-day check, but not for "who logged on today".

.EXAMPLE
    .\Get-AccountReport.ps1
    .\Get-AccountReport.ps1 -InactiveDays 0
    .\Get-AccountReport.ps1 -InactiveDays 60 -OutputFolder "C:\Reports"
#>

param(
    [int]$InactiveDays = 30,
    [string]$OutputFolder = "C:\Scripts\Reports"
)

Import-Module ActiveDirectory

$now    = Get-Date
$cutoff = $now.AddDays(-$InactiveDays)

# --- Step 1: Make sure the output folder exists ------------------------------
if (-not (Test-Path -Path $OutputFolder)) {
    New-Item -Path $OutputFolder -ItemType Directory | Out-Null
}

# --- Step 2: Get every user and the properties we need -----------------------
Write-Host "Checking all users (inactive = no logon in $InactiveDays+ days)..." -ForegroundColor Cyan
$allUsers = Get-ADUser -Filter * -Properties LastLogonDate, LockedOut, Department, WhenCreated

# --- Step 3: Check each user and collect the ones that need attention --------
$flagged = foreach ($u in $allUsers) {
    $reasons = @()

    # Locked out right now?
    if ($u.LockedOut) {
        $reasons += "Locked out"
    }

    # Inactive? Only enabled accounts are checked.
    if ($u.Enabled) {
        if ($u.LastLogonDate) {
            if ($u.LastLogonDate -lt $cutoff) {
                $reasons += "Inactive $InactiveDays+ days"
            }
        }
        elseif ($u.WhenCreated -lt $cutoff) {
            $reasons += "Never logged on"
        }
    }

    # Keep a row for this user only if something was flagged
    if ($reasons.Count -gt 0) {
        if ($u.LastLogonDate) {
            $lastLogon = $u.LastLogonDate.ToString("yyyy-MM-dd HH:mm")
            $daysSince = [int]($now - $u.LastLogonDate).TotalDays
        }
        else {
            $lastLogon = "Never"
            $daysSince = ""
        }

        [PSCustomObject]@{
            Name               = $u.Name
            SamAccountName     = $u.SamAccountName
            Department         = $u.Department
            Location           = ($u.DistinguishedName -split ',', 2)[1]
            Enabled            = $u.Enabled
            LockedOut          = $u.LockedOut
            LastLogon          = $lastLogon
            DaysSinceLastLogon = $daysSince
            Created            = $u.WhenCreated.ToString("yyyy-MM-dd")
            Reason             = $reasons -join "; "
        }
    }
}

# --- Step 4: Show the results and save the CSV -------------------------------
$flagged = @($flagged | Sort-Object Reason, SamAccountName)

Write-Host ""
if ($flagged.Count -eq 0) {
    Write-Host "No locked-out or inactive accounts found. No CSV file was created." -ForegroundColor Green
    exit
}

$flagged | Format-Table Name, SamAccountName, Location, LastLogon, Reason -AutoSize -Wrap | Out-Host

$lockedCount   = @($flagged | Where-Object { $_.Reason -like "*Locked out*" }).Count
$inactiveCount = @($flagged | Where-Object { $_.Reason -like "*Inactive*" -or $_.Reason -like "*Never*" }).Count

$fileName = "AccountReport_{0}.csv" -f $now.ToString("yyyy-MM-dd_HHmm")
$filePath = Join-Path -Path $OutputFolder -ChildPath $fileName
$flagged | Export-Csv -Path $filePath -NoTypeInformation -Encoding UTF8

Write-Host "Locked out: $lockedCount   Inactive or never logged on: $inactiveCount   Total flagged: $($flagged.Count)" -ForegroundColor Cyan
Write-Host "Report saved to: $filePath" -ForegroundColor Green
