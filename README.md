Home Lab: Active Directory, Group Policy, and Help Desk Ticketing

A virtualized small-business IT environment I built to practice what an IT help desk does every day: managing users and permissions in Active Directory, applying Group Policy, supporting a domain-joined workstation, and tracking problems in a ticketing system. I resolved and documented 10 simulated help desk tickets.

<img src="network-diagram.png" alt="Network diagram of the lab" width="760">
What I built
Machine	Operating system	Role	Address
DC01	Windows Server 2022	Domain controller for lab.local: Active Directory, DNS, Group Policy, file share	192.168.10.10
CLIENT01	Windows 11 Enterprise (evaluation)	Domain-joined workstation used to test user problems	192.168.10.20
TICKET01	Ubuntu Server 22.04	osTicket 1.18 help desk (Apache, PHP, MySQL)	192.168.10.30

Everything runs in Oracle VirtualBox 7.2 on one Windows 11 laptop. The three VMs share an isolated internal network, and NAT gives the client and the ticket server internet access for installs.

Skills demonstrated
Active Directory: a domain, 5 organizational units, 3 security groups, and 12 users (plus test accounts created by my scripts); password resets, lockouts, onboarding, offboarding, and account changes.
Group Policy: a domain password and lockout policy (10-character minimum, lockout after 5 attempts), a policy that blocks Control Panel for Sales users, and one that disables USB storage on workstations.
Permissions: a Sales file share controlled by security group membership.
Troubleshooting: DNS misconfiguration, a broken computer trust relationship, a computer in the wrong OU, and policy that was not applying.
Help desk process: 10 tickets in osTicket, each with the issue, troubleshooting, root cause, resolution, and follow-up.
Tools: PowerShell, Group Policy Management, Active Directory Users and Computers, VirtualBox, Ubuntu command line and SSH.
PowerShell automation: scripts for bulk user creation from a CSV, offboarding, and a locked-out and inactive account report with CSV export.
Build screenshots
Domain controller and Active Directory
<img src="screenshots/01-dc01-hostname-ip.png" width="620" alt="DC01 hostname and IP address">

DC01 is named and has a fixed address on the lab network.

<img src="screenshots/02-domain-lab-local.png" width="620" alt="Active Directory domain lab.local">

The lab.local Active Directory domain is created.

<img src="screenshots/03-ad-sales-ou.png" width="420" alt="Sales OU"> <img src="screenshots/04-ad-hr-ou.png" width="420" alt="HR OU"> <img src="screenshots/05-ad-it-ou.png" width="420" alt="IT OU">

Organizational units for Sales (5 users), HR (4), and IT (3), each with its own security group.

Group Policy
<img src="screenshots/06-gpo-block-control-panel.png" width="620" alt="Block Control Panel policy">

The "Sales - Block Control Panel" policy is linked to the Sales OU.

<img src="screenshots/07-gpo-disable-usb.png" width="620" alt="Disable USB storage policy">

The "Workstations - Disable USB Storage" policy is linked to the Workstations OU.

Domain-joined client
<img src="screenshots/08-client-domain-login-whoami.png" width="620" alt="whoami shows lab\mlopez">

CLIENT01 is joined to the domain. A domain user (lab\mlopez) is logged in.

<img src="screenshots/09-control-panel-restricted.png" width="620" alt="Control Panel restricted message">

The Group Policy works: a Sales user is blocked from Control Panel.

<img src="screenshots/10-sales-share-access.png" width="620" alt="Sales share opened from CLIENT01">

A Sales user opens the \\DC01\Sales file share.

Ticketing server
<img src="screenshots/osticket-prerequisites.png" width="520" alt="osTicket prerequisites check">

Ubuntu 22.04 passes osTicket's requirements check.

<img src="screenshots/osticket-install-complete.png" width="520" alt="osTicket installation complete">

osTicket is installed.

<img src="screenshots/osticket-config-locked.png" width="620" alt="Config file permissions and setup folder removed">

After setup I locked the installation down: the config file is read-only, and the installer folder is deleted.

<img src="screenshots/osticket-dashboard.png" width="620" alt="osTicket staff panel">

The staff panel, ready for tickets.

Help desk tickets
#	Problem	Root cause	Fix
1	User forgot password	Forgotten password	Reset the password, forced a change at next logon
2	New employee needs an account	Onboarding	Created the account and added it to the right group
3	Can't open the Sales shared drive	User was missing from the group that grants access	Added her to the group; she signed out and back in
4	Account locked out	Too many failed logins	Unlocked the account and reset the password
5	Computer not applying policy	Computer was in the wrong container	Moved it into the Workstations OU
6	Employee left the company	Offboarding	Disabled the account, removed groups, moved it to a Disabled OU
7	"Trust relationship failed" on login	Computer account password out of sync	Repaired the secure channel with PowerShell
8	Sales user can't open Control Panel	Working as designed (Group Policy)	No change; documented how an exception would be requested
9	Can't reach the domain	DNS pointed to a public server	Set DNS back to the domain controller
10	User name change	Name change	Updated the account name, logon name, and UPN

The full notes for every ticket are in tickets.md.

<img src="screenshots/osticket-closed-tickets.png" width="760" alt="All 10 tickets closed in osTicket">

All 10 tickets resolved and closed.

<img src="screenshots/osticket-ticket-example.png" width="760" alt="Example ticket with internal note">

An example ticket (#5) with its internal note.

Ticket evidence

Each ticket has before-and-after proof.

Ticket 1: forgot password

<img src="screenshots/ticket-01-password-reset-commands.png" width="520"> <img src="screenshots/ticket-01-forced-password-change.png" width="400">

Ticket 2: new employee account

<img src="screenshots/ticket-02-new-user-groups.png" width="620">

Ticket 3: can't access the shared drive (error, fix, result)

<img src="screenshots/ticket-03-before-access-denied.png" width="420"> <img src="screenshots/ticket-03-fix-add-to-group.png" width="420"> <img src="screenshots/ticket-03-after-share-opens.png" width="420">

Ticket 4: account locked out (locked screen, then lockout cleared)

<img src="screenshots/ticket-04-account-locked.png" width="420"> <img src="screenshots/ticket-04-06-verification.png" width="420">

Ticket 5: computer not applying policy (wrong container, policy missing, fix, policy applied)

<img src="screenshots/ticket-05-setup-wrong-container.png" width="420"> <img src="screenshots/ticket-05-before-policy-missing.png" width="420"> <img src="screenshots/ticket-05-fix-move-to-ou.png" width="420"> <img src="screenshots/ticket-05-after-policy-applied.png" width="420">

Ticket 6: employee left (account disabled, removed from group, login refused)

<img src="screenshots/ticket-04-06-verification.png" width="420"> <img src="screenshots/ticket-06-login-disabled.png" width="420">

Ticket 7: trust relationship failed (error, then repaired)

<img src="screenshots/ticket-07-trust-error.png" width="420"> <img src="screenshots/ticket-07-after-repaired.png" width="420">

Ticket 8: Control Panel blocked by policy (working as designed)

<img src="screenshots/ticket-08-policy-and-ou-check.png" width="520"> <img src="screenshots/09-control-panel-restricted.png" width="420">

Ticket 9: can't reach the domain (wrong DNS, policy update fails, fixed)

<img src="screenshots/ticket-09-before-dns-wrong.png" width="420"> <img src="screenshots/ticket-09-before-gpupdate-fails.png" width="420"> <img src="screenshots/ticket-09-after-fixed.png" width="420">

Ticket 10: user name change

<img src="screenshots/ticket-10-name-change.png" width="520"> <img src="screenshots/ticket-10-login-whoami.png" width="400">

PowerShell automation

After resolving the tickets by hand, I wrote three PowerShell scripts that automate the same kinds of tasks. They run on DC01 in PowerShell as Administrator and are in the scripts/ folder.

Script	Automates	What it does
New-BulkUsers.ps1	Ticket 2 (new employee)	Reads a CSV of new hires and creates each account in the right OU and security group, using the same username style as my existing users
Start-Offboarding.ps1	Ticket 6 (employee left)	Disables the account, removes it from its groups, moves it to the Disabled OU, and verifies the result
Get-AccountReport.ps1	Ticket 4 (lockout) and account cleanup	Finds locked-out users and users inactive for 30+ days, and exports them to a CSV
Bulk user creation
powershell
.\New-BulkUsers.ps1                                       # reads C:\Scripts\new-users.csv
.\New-BulkUsers.ps1 -CsvPath C:\Scripts\new-users-3.csv   # reads a different CSV

The CSV has three columns (FirstName, LastName, Department); see new-users.csv. Usernames are the first initial plus the last name in lowercase (Maria Lopez becomes mlopez), the same style as my existing users. Each user is placed in the Sales, IT, or HR OU and added to GG-Sales, GG-IT, or GG-HR.

The temporary password is typed at a prompt, so it is never stored in the CSV or the script, and users must change it at first logon. Rows with a missing field, an unknown department, or a username that already exists are skipped and reported instead of causing errors.

<img src="screenshots/ps-01-bulk-create-run.png" width="760" alt="Bulk creation run">

Three new test users are created from a CSV.

<img src="screenshots/ps-02-bulk-create-verify.png" width="760" alt="Users in the right OUs and groups">

Each user is in the right OU and security group.

<img src="screenshots/ps-03-bulk-create-skips-duplicates.png" width="760" alt="Re-running skips existing users">

Running it again skips all three, so no duplicates are created.

Offboarding
powershell
.\Start-Offboarding.ps1 -Username kbrown

The script shows the account and its groups and asks me to type YES before changing anything. It then disables the account, removes it from its groups, and moves it to the Disabled OU, the same steps as ticket 6, and checks the result at the end. The account is kept, not deleted, for audit and retention. Built-in accounts (Administrator, Guest, krbtgt) are blocked, and running it on an account that is already offboarded does nothing.

<img src="screenshots/ps-04-offboarding-run.png" width="760" alt="Offboarding run">

Before and after: kbrown is disabled, removed from GG-Sales, and moved to the Disabled OU.

<img src="screenshots/ps-05-offboarding-checks.png" width="760" alt="Checks after offboarding">

Only Domain Users is left, he is gone from GG-Sales, and a second run says there is nothing to do.

<img src="screenshots/ps-09-disabled-ou.png" width="520" alt="Disabled OU in Active Directory Users and Computers">

Both offboarded accounts are in the Disabled OU: nbrooks (ticket 6, done by hand) and kbrown (done by the script).

Locked-out and inactive account report
powershell
.\Get-AccountReport.ps1
.\Get-AccountReport.ps1 -InactiveDays 0   # test setting: flags every enabled user

The report lists accounts that are locked out right now, plus enabled accounts that have not logged on in 30+ days (or were created 30+ days ago and never logged on). Disabled accounts are left out because offboarding already handled them. Results are shown on screen and saved to a time-stamped CSV in C:\Scripts\Reports.

With the default 30-day setting my lab had nothing inactive yet, because it is only a few weeks old. I tested the report with -InactiveDays 0, which flags every enabled user, and by locking out a test user with five failed logins simulated from DC01 in PowerShell.

<img src="screenshots/ps-06-report-test-run.png" width="760" alt="Report normal run and test run">

The normal 30-day run finds nothing, as expected for a lab that is only a few weeks old. The test run with the threshold set to 0 flags every enabled user (offboarded accounts like kbrown are not listed).

<img src="screenshots/ps-07-report-lockout.png" width="760" alt="Locked-out user in the report">

After five failed logins, lpark is locked out and the report catches him.

<img src="screenshots/ps-08-report-csv.png" width="760" alt="Saved CSV">

The saved CSV contains the same result.

Limitations of the scripts
The scripts were tested on DC01 only, using test accounts I created for this purpose. In a real environment they would run from an admin workstation.
Active Directory refreshes last-logon data only every 9 to 14 days, so the inactive check is accurate for a 30-day window but not for "who logged on today."
Offboarding covers only the Active Directory steps from ticket 6. It does not handle mailboxes, equipment, or file ownership.
The scripts do not write a log file; the on-screen output and the CSV report are the record.
What I learned
A user's access comes from the groups they belong to, and a change only reaches them after a new sign-in.
Group Policy depends on where an object sits in Active Directory. A computer in the wrong container never receives the policy.
Domain-joined computers need the domain controller as their DNS server, or they cannot find the domain.
Writing the root cause and follow-up for each ticket turns a quick fix into something the next person can use.
Limitations
This is a simulated environment: the users, tickets, and reporter emails are made up. Tickets were created by me to practice, not reported by real users.
The Windows installs are evaluation versions, and the domain has a single domain controller with no backup.
I reach the osTicket staff panel from the host laptop's browser (through a VirtualBox port forward). I did not test opening it from CLIENT01.
Passwords are not stored in this repository.
Files
File	What it is
tickets.md	The 10 ticket notes
commands-used.md	The main commands used to build each machine
network-diagram.png / .svg	Lab network diagram
screenshots/	Evidence for each stage and ticket
scripts/	The three PowerShell scripts and a sample CSV

### Limitations

- The scripts were tested on DC01 only, using test accounts I created for this purpose. In a real environment they would run from an admin workstation.
- Active Directory refreshes last-logon data only every 9 to 14 days, so the inactive check is accurate for a 30-day window but not for "who logged on today."
- Offboarding covers only the Active Directory steps from ticket 6. It does not handle mailboxes, equipment, or file ownership.
- The scripts do not write a log file; the on-screen output and the CSV report are the record.

## What I learned
- A user's access comes from the groups they belong to, and a change only reaches them after a new sign-in.
- Group Policy depends on where an object sits in Active Directory. A computer in the wrong container never receives the policy.
- Domain-joined computers need the domain controller as their DNS server, or they cannot find the domain.
- Writing the root cause and follow-up for each ticket turns a quick fix into something the next person can use.

## Limitations
- This is a **simulated environment**: the users, tickets, and reporter emails are made up. Tickets were created by me to practice, not reported by real users.
- The Windows installs are **evaluation versions**, and the domain has a single domain controller with no backup.
- I reach the osTicket staff panel from the host laptop's browser (through a VirtualBox port forward). I did not test opening it from CLIENT01.
- Passwords are not stored in this repository.

## Files
| File | What it is |
|---|---|
| [`tickets.md`](tickets.md) | The 10 ticket notes |
| [`commands-used.md`](commands-used.md) | The main commands used to build each machine |
| `network-diagram.png` / `.svg` | Lab network diagram |
| `screenshots/` | Evidence for each stage and ticket |
| [`scripts/`](scripts/) | The three PowerShell scripts and a sample CSV |
