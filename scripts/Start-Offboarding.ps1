<#
.SYNOPSIS
    Offboards a user in the lab.local domain (same steps as ticket 6).

.DESCRIPTION
    For the username you give it, this script:
      1. disables the account
      2. removes the account from its security groups
      3. moves the account to the Disabled OU
    The account is kept, not deleted, for audit and retention.
    It shows you the account first and asks you to type YES before
    changing anything. At the end it checks that all three steps worked.

.NOTES
    Lab: lab.local. Run on DC01 in PowerShell as Administrator.
    "Domain Users" is the account's primary group. Active Directory does
    not allow removing it, so it stays.

.EXAMPLE
    .\Start-Offboarding.ps1 -Username kbrown
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$Username
)

Import-Module ActiveDirectory

# --- Lab settings ------------------------------------------------------------
$disabledOU        = "OU=Disabled,DC=lab,DC=local"
$protectedAccounts = @("Administrator", "Guest", "krbtgt")

# --- Step 1: Safety checks ---------------------------------------------------
if ($Username -notmatch '^[a-zA-Z0-9._-]+$') {
    Write-Host "That username has characters I don't expect. Use letters and numbers only, like kbrown." -ForegroundColor Red
    exit
}

if ($protectedAccounts -contains $Username) {
    Write-Host "'$Username' is a built-in account and cannot be offboarded with this script." -ForegroundColor Red
    exit
}

$user = Get-ADUser -Filter "SamAccountName -eq '$Username'" -Properties MemberOf
if (-not $user) {
    Write-Host "No user named '$Username' was found in Active Directory." -ForegroundColor Red
    exit
}

if ((-not $user.Enabled) -and ($user.DistinguishedName -like "*$disabledOU")) {
    Write-Host "'$Username' is already offboarded (disabled and in the Disabled OU). Nothing to do." -ForegroundColor Yellow
    exit
}

# --- Step 2: Show the account and ask for confirmation -----------------------
$groupNames = @($user.MemberOf | ForEach-Object { ($_ -split ',')[0] -replace '^CN=', '' })
if ($groupNames.Count -eq 0) { $groupNames = @("(none besides Domain Users)") }

Write-Host ""
Write-Host "About to offboard this account:" -ForegroundColor Cyan
Write-Host "  Name:     $($user.Name) ($($user.SamAccountName))"
Write-Host "  Location: $($user.DistinguishedName)"
Write-Host "  Enabled:  $($user.Enabled)"
Write-Host "  Groups:   $($groupNames -join ', ')"
Write-Host ""

$answer = Read-Host "Type YES to continue"
if ($answer -ne "YES") {
    Write-Host "Cancelled. No changes were made." -ForegroundColor Yellow
    exit
}

# --- Step 3: Do the offboarding ----------------------------------------------
try {
    # 3a. Disable the account
    Disable-ADAccount -Identity $user -ErrorAction Stop
    Write-Host "DONE: account disabled" -ForegroundColor Green

    # 3b. Remove the account from every group it belongs to
    foreach ($groupDN in $user.MemberOf) {
        $groupName = ($groupDN -split ',')[0] -replace '^CN=', ''
        Remove-ADGroupMember -Identity $groupDN -Members $user -Confirm:$false -ErrorAction Stop
        Write-Host "DONE: removed from $groupName" -ForegroundColor Green
    }

    # 3c. Move the account to the Disabled OU (last, because it changes the account's address)
    Move-ADObject -Identity $user.DistinguishedName -TargetPath $disabledOU -ErrorAction Stop
    Write-Host "DONE: moved to $disabledOU" -ForegroundColor Green
}
catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Offboarding did not finish. Check the account in Active Directory Users and Computers before trying again." -ForegroundColor Yellow
    exit
}

# --- Step 4: Verify the result -----------------------------------------------
$after = Get-ADUser -Identity $user.ObjectGUID -Properties MemberOf

Write-Host ""
Write-Host "Verification:" -ForegroundColor Cyan
Write-Host "  Enabled:          $($after.Enabled)"
Write-Host "  Location:         $($after.DistinguishedName)"
Write-Host "  Groups remaining: $(@($after.MemberOf).Count)"

if ((-not $after.Enabled) -and ($after.DistinguishedName -like "*$disabledOU") -and (@($after.MemberOf).Count -eq 0)) {
    Write-Host "VERIFIED: $Username is disabled, in the Disabled OU, and has no group memberships." -ForegroundColor Green
}
else {
    Write-Host "WARNING: one of the steps did not apply. Check the account in Active Directory Users and Computers." -ForegroundColor Yellow
}
