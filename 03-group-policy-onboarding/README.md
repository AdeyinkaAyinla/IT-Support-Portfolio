# Project 03: Group Policy and Onboarding (Joiner-Mover-Leaver)

**Level:** L1/L2 · **Status:** ✅ Complete · **Built:** December 2026

> 🎥 Demo video: *coming soon*

## Scenario

**Liffey Logistics Ltd** now has a domain (see [Project 02](../02-active-directory-lab/)), but new laptops are still set up by hand, staff map their own drives, unattended PCs stay unlocked, and starters are created one at a time, with typos.

I was asked to:
- hand out network settings automatically,
- join company PCs to the domain,
- push drives and security settings centrally with Group Policy, and
- make the **JML (Joiner-Mover-Leaver)** process fast, consistent and auditable with PowerShell.

## Skills demonstrated

DHCP (Dynamic Host Configuration Protocol) · DNS (Domain Name System) reverse lookup zones · Windows 11 client build · domain join · GPO (Group Policy Object) design · Group Policy Preferences drive maps with item-level targeting · screen-lock and USB storage policies · `gpupdate` / `gpresult` troubleshooting · least privilege and UAC (User Account Control) elevation · PowerShell bulk user creation from CSV (Comma-Separated Values) · error handling with `try/catch` · joiner, mover and leaver processes

## Lab environment

| Component | Detail |
| --- | --- |
| Hypervisor | Oracle VirtualBox 7.2 on a Windows 11 Pro laptop |
| Domain controller | `LL-DC01`: Windows Server 2025, `192.168.10.10` (AD DS, DNS, **DHCP**) |
| Client | `LL-PC02`: Windows 11 Pro, 2 vCPU, 4 GB RAM, 64 GB disk, TPM 2.0, UEFI |
| Lab network | VirtualBox NAT Network `LabNet`: `192.168.10.0/24` |
| Domain | `liffeylogistics.local` (NetBIOS `LIFFEYLOGISTICS`) |

All names, users and data are fictional. No real passwords are published.

## Design

**GPOs are linked to the OU that holds the right kind of object:**

```
liffeylogistics.local
 ├─ Staff ◄──────────── LL-User-DriveMaps      (User Configuration)
 │   ├─ Finance            F: \\LL-DC01\Finance  → only SG-Finance (item-level targeting)
 │   ├─ Sales              S: \\LL-DC01\Company  → all staff
 │   ├─ Operations
 │   └─ IT
 ├─ Workstation ◄────── LL-Computer-Security   (Computer Configuration)
 │   └─ LL-PC02            • lock after 600 s (10 min) of inactivity
 │                         • deny all removable storage (USB)
 ├─ Groups
 └─ Leavers
```

**DHCP scope `LL-Office`:** `192.168.10.100–200`, 8-day lease, options **003** Router `192.168.10.1`, **006** DNS `192.168.10.10`, **015** domain `liffeylogistics.local`.

## Steps

### 1. DHCP on the domain controller
```powershell
Install-WindowsFeature DHCP -IncludeManagementTools
Add-DhcpServerInDC -DnsName "LL-DC01.liffeylogistics.local" -IPAddress 192.168.10.10
Add-DhcpServerv4Scope -Name "LL-Office" -StartRange 192.168.10.100 -EndRange 192.168.10.200 -SubnetMask 255.255.255.0 -State Active
Set-DhcpServerv4OptionValue -ScopeId 192.168.10.0 -Router 192.168.10.1 -DnsServer 192.168.10.10 -DnsDomain "liffeylogistics.local"
netsh dhcp add securitygroups
Restart-Service DHCPServer
```
The server is **authorised in AD**, so only approved DHCP servers can hand out addresses in the domain.

![DHCP scope and service](screenshots/01-dhcp-scope-and-service.png)

### 2. Build the Windows 11 client
Built `LL-PC02` in VirtualBox (TPM 2.0, UEFI, Secure Boot) on the `LabNet` network. It received its whole network configuration from the new DHCP server without any manual settings:

![Client DHCP lease](screenshots/02-client-dhcp-lease.png)

### 3. DNS checks, including a reverse lookup zone
`nslookup` initially answered `Server: UnKnown` because there was no reverse lookup zone. I added one, plus a PTR (pointer) record for the DC:
```powershell
Add-DnsServerPrimaryZone -NetworkId "192.168.10.0/24" -ReplicationScope Domain
Add-DnsServerResourceRecordPtr -ZoneName "10.168.192.in-addr.arpa" -Name "10" -PtrDomainName "LL-DC01.liffeylogistics.local"
```
![DNS forward and reverse](screenshots/03-dns-forward-and-reverse.png)

### 4. Join the domain
The first join attempt failed: **Windows 11 Home can't join a domain** (see Troubleshooting). After upgrading to **Pro**, I renamed the PC and joined it straight into the Workstation OU:
```powershell
Rename-Computer -NewName "LL-PC02" -Restart
Add-Computer -DomainName "liffeylogistics.local" -OUPath "OU=Workstation,DC=liffeylogistics,DC=local" -Credential LIFFEYLOGISTICS\Administrator -Restart
```
![Upgraded to Pro](screenshots/04-upgraded-to-pro.png)
![Signing in as a domain user](screenshots/06-domain-signin.png)
![whoami and hostname](screenshots/07-whoami-aoife.png)
![LL-PC02 in the Workstation OU](screenshots/08-pc-in-workstation-ou.png)

### 5. User GPO: mapped drives (LL-User-DriveMaps)
Linked to **Staff**. Under *User Configuration → Preferences → Windows Settings → Drive Maps*:
- **F:** `\\LL-DC01\Finance`, using **item-level targeting** so only members of `SG-Finance` get it
- **S:** `\\LL-DC01\Company`, for all staff

One GPO serves every department, so there's no need for a GPO per team.

![Drive map settings](screenshots/09-drivemap-settings.png)

Verified on the client as Aoife (Finance):
```
gpupdate /force
gpresult /r /scope user
```
This shows `LL-User-DriveMaps` applied and membership of `SG-Finance` and `SG-All_staff`:

![gpresult user](screenshots/10-gpresult-user.png)

### 6. Computer GPO: security baseline (LL-Computer-Security)
Linked to **Workstation**:
- *Security Options → Interactive logon: Machine inactivity limit* = **600 seconds**: unattended PCs lock themselves.
- *Administrative Templates → System → Removable Storage Access → All Removable Storage classes: Deny all access* = **Enabled**: data can't leave on a USB stick.

![USB deny policy](screenshots/11-usb-deny-policy.png)

Running `gpresult /r /scope computer` as Aoife returned **Access Denied**. That's the expected behaviour: she's a standard user. I elevated with a separate domain admin account through UAC:

![gpresult computer](screenshots/12-gpresult-computer.png)

A full HTML report for the ticket record, with no errors and both GPOs applied:
```
gpresult /user LIFFEYLOGISTICS\aoife.murphy /h C:\gpreport.html /f
```
![gpresult HTML report](screenshots/13-gpresult-html-report.png)

### 7. Joiners: bulk-create starters from an HR CSV
HR's starter list ([`scripts/new-starters.csv`](scripts/new-starters.csv)):

![New starters CSV](screenshots/14-new-starters-csv.png)

[`scripts/New-Starters.ps1`](scripts/New-Starters.ps1) builds the `firstname.lastname` logon name automatically (so there can be no typos), creates each account in its department OU, adds `SG-<Department>` and `SG-All_staff`, forces a password change at first logon, skips existing users, and **reports failures honestly** with `-ErrorAction Stop` and `try/catch`.

The first run exposed a real bug (see Troubleshooting). After the fix, all five accounts were confirmed:

![New starters fixed](screenshots/15-new-starters-fixed.png)

### 8. Movers and leavers
**Mover:** Declan Moran moved from Sales to Operations ([`scripts/Set-Mover.ps1`](scripts/Set-Mover.ps1)). He was moved to the new OU, **removed from SG-Sales** and added to SG-Operations, which prevents "access creep".

![Mover Declan](screenshots/16-mover-declan.png)

**Leaver:** Liam Nolan, ticket `LL-1001` ([`scripts/Invoke-Leaver.ps1`](scripts/Invoke-Leaver.ps1)). The account was **disabled, not deleted**, all groups were removed, the date and ticket were recorded, and it was moved to Leavers for the retention period.

![Leaver Liam](screenshots/17-leaver-liam.png)

## Troubleshooting I did

| Problem | Diagnosis | Fix |
| --- | --- | --- |
| Windows 11 installer showed only a black screen, with no error | VM settings (UEFI, TPM 2.0, video, ISO attached) were verified as correct, and the server VM booted fine on the same host, so the install media or Secure Boot trust was the suspect | Reset the Secure Boot keys, then rebuilt the VM with fresh install media |
| An existing Windows VM couldn't be used because its password was unknown | Unknown machine state | Reimaged (built a new VM) rather than trying to break in, which is the standard approach for an unknown device |
| `ipconfig` showed "Lease Obtained … 1890" | The VM clock or time zone was wrong; Kerberos allows only 5 minutes of time difference | Checked the clock before joining; the time syncs from the DC after the join. Set the time zone to Dublin |
| `nslookup` returned `Server: UnKnown` | No reverse lookup zone or PTR record for the DC | Created the `10.168.192.in-addr.arpa` zone and a PTR record |
| DNS cmdlets "not recognized" | They were run in **Command Prompt** on the **client** | Ran them in **PowerShell** on the **DC** |
| `Add-Computer`: "parameter 'DomainName' is specified more than once" | The command was pasted twice (`-RestartAdd-Computer`) | Cleared the line and pasted once; read the error before changing anything |
| `Add-Computer`: **"The request is not supported"** | DNS and ping were fine, so I checked the edition with `Get-CimInstance Win32_OperatingSystem`: **Windows 11 Home**, which can't join a domain | Upgraded to **Pro** with Microsoft's generic edition key, then renamed and joined in separate steps |
| `Set-ADAccountPassword`: "Cannot find an object with identity aoife.murphy" | Searched by display name with `Get-ADUser -Filter "Name -like '*Aoife*'"`: the logon name had been created as **`aiofe.murphy`** | Corrected the SamAccountName and UPN (User Principal Name) with `Set-ADUser` |
| `gpresult /r /scope computer`: Access Denied | A standard user can't read computer policy data (least privilege working as intended) | Elevated with a domain admin account through UAC |
| `gpresult /h`: "user does not have RSoP data" | The elevated admin account had never logged on to that PC, so it had no RSoP (Resultant Set of Policy) data | Added `/user LIFFEYLOGISTICS\aoife.murphy` |
| Bulk script printed **CREATED** for every user, but each `New-ADUser` had thrown a password-complexity error | The temporary password broke the domain policy (`Get-ADDefaultDomainPasswordPolicy`: minimum 7 characters, complexity on). It was a **non-terminating error**, so the script carried on and printed success; the accounts were left **disabled with no password** | Reset compliant passwords and enabled the accounts. Rewrote the scripts with `-ErrorAction Stop` and `try/catch`, so failures are reported, not hidden |
| Password still rejected when typed at the hidden `Read-Host` prompt | The text typed into the masked prompt didn't match what was intended (likely a VM keyboard-layout mismatch) | Proved it by passing a known compliant value (lab only), then checked the VM keyboard layout |

## Security considerations

- **Least privilege:** users are standard users and not local admins; admin tasks use a separate account through UAC.
- **Screen lock** after 10 minutes and **USB storage blocked**: common GDPR (General Data Protection Regulation) and ISO 27001 controls against data leaving the office.
- **Group-based access:** drives and permissions follow security-group membership, never individual users.
- **Temporary passwords are forced to change at first logon**, so IT never knows a user's real password.
- **Movers lose their old access** (no access creep); **leavers are disabled the same day**, with an audit trail and a retention period before deletion.
- **Rogue DHCP protection:** the DHCP server is authorised in AD.
- Plain-text passwords in a script were used **only** for a lab diagnostic. In production, use a masked prompt or a password vault.

## Results

- New PCs get their network configuration automatically and join the domain in one command.
- Drives and security settings arrive by policy, the same way on every PC.
- Starters are created from an HR file in seconds, with consistent names, OUs and groups.
- Movers and leavers follow a repeatable, auditable process.

## What I learned / what I'd do in production

- **Read the exact error first.** "Password incorrect", "request not supported" and "parameter specified twice" each pointed to a completely different cause.
- **Don't trust a script's own success messages.** Verify independently in AD, and build in error handling.
- **Check the edition early.** Home editions can't join a domain, which is why companies buy business-grade devices.
- In production, I'd use **Windows Autopilot and Intune** for device setup (Project 06), DHCP **failover** across two servers, and HR-system-driven provisioning (Entra ID / Microsoft 365 in Projects 04–05).
- **Next:** Microsoft 365 administration (Project 04).

---

[← Back to portfolio](../README.md)
