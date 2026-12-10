# Project 02: Active Directory Domain Lab

**Level:** L1/L2 · **Status:** ✅ Complete · **Built:** October–December 2026

> 🎥 Demo video: *coming soon*

## Scenario

**Liffey Logistics Ltd** (25 staff, Dublin) runs standalone PCs with local accounts. Nobody can manage users centrally, leavers keep their access, and department files are scattered across individual PCs.

I was asked to build a central Windows domain so IT can manage **users, groups, access, file shares and printers in one place**, and to set up the everyday service desk processes: password resets, account lockouts and leaver offboarding.

## Skills demonstrated

Windows Server 2025 · AD DS (Active Directory Domain Services) · DNS (Domain Name System) · OU (Organizational Unit) design · security groups · user provisioning · password reset and account unlock · account lockout policy (Group Policy) · leaver offboarding · SMB (Server Message Block) file shares · NTFS (New Technology File System) permissions · Effective Access · Print Server · Print Spooler troubleshooting · PowerShell · `icacls`

## Lab environment

| Component | Detail |
| --- | --- |
| Hypervisor | Oracle VirtualBox 7 on a Windows 11 Pro laptop (i7, 16 GB RAM) |
| Server VM | `LL-DC01`: Windows Server 2025 Datacenter Evaluation (Desktop Experience), 2 vCPU, 8 GB RAM, 80 GB disk |
| Lab network | VirtualBox NAT Network `LabNet`: `192.168.10.0/24`, VirtualBox DHCP disabled |
| Server IP | `192.168.10.10` (static) · gateway `192.168.10.1` |
| Domain | `liffeylogistics.local` (NetBIOS `LIFFEYLOGISTICS`) |
| DNS | Server points to itself (`127.0.0.1`); forwarders `8.8.8.8` and `1.1.1.1` |

All names, users and data are fictional. No real passwords are published.

## Design

**OU structure**: users, groups and computers are kept in separate OUs, so Group Policy can be applied per department:

```
liffeylogistics.local
 ├─ Staff
 │   ├─ Finance        (Aoife Murphy, Ciaran Walsh)
 │   ├─ Sales          (Niamh OBrien, Sean Kelly)
 │   ├─ Operations     (Patrick Byrne)
 │   └─ IT             (Emma Doyle, Conor Brennan)
 ├─ Groups             (SG-Finance, SG-Sales, SG-Operations, SG-IT, SG-All_staff)
 ├─ Workstation        (company PCs, for the Intune/Group Policy projects)
 └─ Leavers            (disabled accounts awaiting deletion)
```

**Access model**: permissions are only ever given to **security groups**, never to individual users. Naming convention: `firstname.lastname`, with no accents or apostrophes, to avoid sign-in issues.

## Steps

### 1. Build the server
Installed Windows Server 2025 (Desktop Experience) in VirtualBox, skipping unattended install so I could choose the edition myself. Installed Guest Additions and took a clean-install snapshot.

![Server installed](screenshots/01-server-installed.png)
![Server Manager](screenshots/02-server-manager-dashboard.png)

### 2. Rename and set a static IP
A domain controller needs a fixed address, because every client finds the domain through it.
```powershell
Rename-Computer -NewName "LL-DC01" -Force -Restart
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.10.10 -PrefixLength 24 -DefaultGateway 192.168.10.1
```
Verified with `ipconfig`, then pinged the gateway and `8.8.8.8`.

![Static IP and connectivity](screenshots/03-static-ip-and-connectivity.png)

### 3. Install AD DS and create the domain
```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName "liffeylogistics.local" -DomainNetbiosName "LIFFEYLOGISTICS" -InstallDns
```
I also corrected the server's time zone (it had defaulted to Pacific Time) to Dublin, because Kerberos authentication depends on accurate time.

![AD DS role installed](screenshots/04-adds-role-installed.png)
![Domain created](screenshots/05-domain-created.png)

### 4. Configure DNS
Pointed the server's DNS client to itself and set public forwarders for external names. Tested internal name resolution, external resolution and end-to-end connectivity:
```
nslookup liffeylogistics.local   → 192.168.10.10
nslookup google.com              → resolved via forwarders
ping google.com                  → replies
```
![DNS tests](screenshots/06-dns-tests.png)

### 5. Build the OU structure, groups and users
Created the OUs, five security groups (Global scope, Security type) and eight staff accounts, each with "User must change password at next logon", then added them to their department group and `SG-All_staff`.

![OU structure](screenshots/07-ou-structure.png)
![Security groups](screenshots/08-security-groups.png)
![SG-All_staff membership](screenshots/09-group-membership-all-staff.png)

### 6. Everyday L1 tasks: password reset, lockout and unlock
- **Password reset:** identity verified first (call-back to the directory number), then reset with "must change at next logon".
- **Lockout policy:** set in the Default Domain Policy: lock after **5** failed attempts, for **15 minutes**.
- **Lockout test:** triggered a lockout on `sean.kelly` with repeated wrong passwords, confirmed it in ADUC (Active Directory Users and Computers), then unlocked it:
```powershell
Search-ADAccount -LockedOut
Unlock-ADAccount -Identity sean.kelly
```
![Account lockout policy](screenshots/10-account-lockout-policy.png)
![Account locked out](screenshots/11-account-locked-out.png)

### 7. Leaver offboarding
For a leaver (Siobhan Ryan, Operations), with HR approval: **disabled** the account (not deleted), reset the password, removed all group memberships except Domain Users, added an audit description (`Leaver – disabled – approved by HR – INC0001`) and moved the account to the **Leavers** OU.

### 8. Secure department file shares
Created `C:\share\Finance` and `C:\share\Company`.
- **Share permissions:** `Authenticated Users: Change` (broad, so access is controlled in one place)
- **NTFS permissions:** inheritance disabled, the default `Users` group removed, then:
  - Finance → `SG-Finance: Modify`
  - Company → `SG-All_staff: Modify`

Verified with Effective Access and PowerShell:
```powershell
(Get-Acl C:\share\Finance).Access | Format-Table IdentityReference, FileSystemRights, AccessControlType
Get-ADGroupMember SG-Finance -Recursive | Select Name
```
![Finance share](screenshots/12-finance-share.png)
![Finance NTFS permissions](screenshots/13-finance-ntfs-permissions.png)
![Finance ACL and group members](screenshots/14-finance-acl-and-group-members.png)
![Company ACL](screenshots/15-company-acl.png)

### 9. Print server and queue troubleshooting
Installed the Print Server role and added a shared TCP/IP printer for Finance (`192.168.10.50`, Generic / Text Only driver). Then I reproduced the most common printer ticket: a stuck job blocking the queue. I cleared it and restarted the Print Spooler:
```powershell
Restart-Service Spooler
Get-Service Spooler
```
![Print server printer](screenshots/16-print-server-printer.png)
![Stuck print queue](screenshots/17-stuck-print-queue.png)
![Spooler restarted](screenshots/18-spooler-restarted.png)

## Troubleshooting I did

| Problem | Diagnosis | Fix |
| --- | --- | --- |
| VM showed a blank screen and didn't boot | The "Press any key to boot from CD" prompt was missed, and the wizard had tried to run an unattended install | Turned off unattended install, checked the ISO was attached and the boot order, and pressed a key at boot |
| New computer name didn't appear | The rename only applies after a restart, and Server Manager was showing cached information | Renamed with `Rename-Computer -Force -Restart`, verified with `hostname` |
| DC promotion asked for credentials | The wrong deployment option was selected ("existing domain") | Chose **Add a new forest** |
| External DNS lookups unreliable after promotion | DNS forwarders contained an unreachable gateway (`192.168.10.1`) and a typo (`8.8.8.8.8`) | Removed both and set `8.8.8.8` and `1.1.1.1`; verified with `nslookup` |
| "Name Not Found" when adding a user to a group | The logon name didn't match what was typed | Searched by display name, checked the **User logon name** on the Account tab, and corrected it to the naming convention |
| Needed proof that a Sales user couldn't open Finance | Checked folder ACL entries, the user's groups, and SG-Finance's nested membership | Confirmed with `Get-Acl` and `Get-ADGroupMember -Recursive`: only Finance staff have access |
| Staff could open but not save files in Company | `SG-All_staff` had **ReadAndExecute** instead of Modify | `icacls C:\share\Company /grant "LIFFEYLOGISTICS\SG-All_staff:(OI)(CI)M"`, verified with `Get-Acl` |
| Print job stuck in queue | No response from the printer port, so the job blocked the queue | Cancelled all documents and restarted the Print Spooler |

## Security considerations

- **Least privilege:** access is granted to groups, with **Modify** rather than Full Control, so users can't change permissions or take ownership.
- **Default access removed:** inheritance disabled and `BUILTIN\Users` removed, because every domain user belongs to that group.
- **Brute-force protection:** account lockout after 5 failed attempts.
- **Identity verification** before every password reset, a common social-engineering target.
- **Leavers disabled immediately**, with group memberships removed and an audit trail in the account description (supports ISO 27001 and GDPR (General Data Protection Regulation) audits).
- **Protected OUs** prevent accidental deletion of whole departments.
- **Verification, not assumption:** every permission change was checked with Effective Access or PowerShell before being treated as done.

## Results

- A working domain, `liffeylogistics.local`, with internal and external DNS resolution.
- Users, groups and computers organised by department, ready for Group Policy.
- Repeatable starter, password-reset, unlock and leaver processes.
- Department file shares that only the right group can open, proven by evidence.
- A central print server, plus a tested fix for the most common printer ticket.

## What I learned / what I'd do in production

- In production, file and print services would run on a **separate member server**, not on the domain controller, and there would be **at least two domain controllers** for redundancy.
- I'd use a domain name the company owns (e.g. `ad.liffeylogistics.ie`) rather than `.local`.
- I'd automate starters and leavers with PowerShell scripts linked to HR tickets (coming in Projects 03 and 08).
- **Next:** add a DHCP (Dynamic Host Configuration Protocol) scope, join a Windows 11 client to the domain, sign in as Finance and Sales users to test access end to end, and deploy drive mappings and printers with Group Policy (Project 03).

---

[← Back to portfolio](../README.md)
