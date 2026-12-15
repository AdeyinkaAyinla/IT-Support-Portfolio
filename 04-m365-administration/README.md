# Project 04: Microsoft 365 Administration

**Level:** L1/L2 · **Status:** ✅ Complete · **Built:** December 2026

> 🎥 Demo video: *coming soon*

## Scenario

**Liffey Logistics Ltd** (see [Projects 02](../02-active-directory-lab/) and [03](../03-group-policy-onboarding/)) is moving email, files and collaboration to Microsoft 365. I was asked to run the tenant the way an MSP (Managed Service Provider) would:
- licence staff without waste,
- set up shared and room mailboxes,
- create department Teams, including an external guest,
- lock down sensitive Finance files, and
- work a queue of real helpdesk tickets from start to finish.

## Skills demonstrated

Microsoft 365 admin centre · Microsoft Entra ID · Exchange admin centre · SharePoint admin centre · group-based licensing · bulk user creation (CSV) · usage location · shared and room (resource) mailboxes · booking policies · Microsoft 365 groups and Teams · B2B (business-to-business) guest access · SharePoint external sharing · breaking permission inheritance · password reset with identity verification · message trace and NDR (Non-Delivery Report) analysis · Full Access and Send As permissions · online archive · leaver offboarding (convert to shared mailbox, licence reclaim)

## Tenant

| Item | Detail |
| --- | --- |
| Tenant | `LiffeyLogistics.onmicrosoft.com` (Microsoft 365 Business Premium trial, 25 licences) |
| Admin | Dedicated Global Administrator account, protected with MFA (Multi-Factor Authentication) |
| Staff | Aoife Murphy, Ciaran Walsh (Finance) · Niamh OBrien, Sean Kelly (Sales) · Patrick Byrne (Operations) · Emma Doyle (IT) |

All names and data are fictional. No passwords are published, and personal email addresses are blurred.

## Design

```
Licensing      LIC-BusinessPremium (security group) ──► Microsoft 365 Business Premium
               members: all staff  →  licence follows group membership

Mailboxes      accounts@   Shared mailbox  (no licence)  → Aoife, Ciaran (+ Patrick, ticket LL-2003)
               boardroom@  Room mailbox    (no licence)  → auto-accept, conflicts declined

Teams          Finance (Private)  owner Aoife, member Ciaran
               Sales   (Private)  owner Niamh, member Sean, + external guest (marketing agency)

SharePoint     Finance site: external sharing OFF
               └─ Documents/Payroll: inheritance broken → Finance Owners only
```

## Steps

### 1. Create the tenant
Signed up for Microsoft 365 Business Premium, the plan most small Irish businesses use. It includes Exchange Online, Teams, SharePoint, Entra ID P1, Intune and Defender for Business. I skipped the setup wizard's "add users" step so licensing could be designed properly first.

![Tenant created](screenshots/01-tenant-created.png)
![Business Premium licences](screenshots/02-business-premium-licences.png)

### 2. Group-based licensing and bulk users
- Created the security group **`LIC-BusinessPremium`** in Entra and assigned the Business Premium licence **to the group**. Group licence assignment has moved to the Microsoft 365 admin centre (Billing → Licences → Assign licences), and I followed the in-portal banner to find it.
- Created 6 staff from a CSV ([`samples/liffey-m365-users.csv`](samples/liffey-m365-users.csv)) with **usage location set to Ireland** and **no direct licence**.
- Added the staff to the group. Licensing applied asynchronously, going from 1/25 to 7/25. The shared and room mailboxes stayed **unlicensed**.

![Licence assigned to group](screenshots/03-licence-group-assigned.png)
![Bulk users created](screenshots/04-bulk-users-created.png)
![Licence group members](screenshots/05a-licence-group-members.png)
![7 of 25 assigned via group](screenshots/05-users-licensed-via-group.png)

### 3. Shared and room mailboxes
- **accounts@**: a shared mailbox for supplier invoices. Members Aoife and Ciaran. No licence needed, and direct sign-in is blocked.
- **Boardroom**: a room mailbox (capacity 10, Dublin) created in the **Exchange admin centre**. Repeating meetings allowed, work hours only, 180-day booking window, 8-hour maximum, auto-processing, and clashing requests declined.

![Accounts shared mailbox](screenshots/06-shared-mailbox-accounts.png)
![Boardroom booking options](screenshots/07-room-mailbox-boardroom.png)

### 4. Teams and an external guest
Created **Finance** and **Sales** as private Microsoft 365 groups with Teams. Each Team also gets a mailbox, calendar and SharePoint site. Invited an external marketing-agency contact as a **B2B guest** and added them to Sales only.

![Finance and Sales teams](screenshots/08-teams-finance-sales.png)
![Guest user in Entra (User type: Guest)](screenshots/10-guest-user-entra.png)
![Guest added to Sales](screenshots/11-guest-added-to-sales.png)
![Sales members including the guest](screenshots/11a-sales-team-with-guest.png)

### 5. Secure Finance's files in SharePoint
- **Finance site external sharing → "Only people in your organisation"** (SharePoint admin centre).
- Created a **Payroll** folder, turned off resharing by editors, **stopped inheriting permissions**, and removed Finance Members and Finance Visitors, leaving **Finance Owners only**.
- **Verified** with *Check Permissions*: Ciaran Walsh (a Finance member) has **None** on Payroll.

![External sharing off](screenshots/12-finance-site-external-sharing-off.png)
![Payroll unique permissions](screenshots/13-payroll-unique-permissions.png)
![Ciaran has no access to Payroll](screenshots/13a-ciaran-no-access-to-payroll.png)

## Helpdesk tickets

### LL-2001: "I've forgotten my password" (Ciaran Walsh)
| | |
| --- | --- |
| **Investigation** | Verified the caller's identity by call-back to the number on file before any change, to guard against vishing (voice phishing) |
| **Fix** | Reset in the admin centre with an auto-generated password and *require change at next sign-in* |
| **Verification** | Signed in as Ciaran in a private window: forced to set a new password |

![Password reset](screenshots/14-ticket-password-reset.png)
![Forced password change](screenshots/14a-forced-password-change.png)

### LL-2002: "A supplier's invoice email never arrived" (Aoife Murphy)
| | |
| --- | --- |
| **Investigation** | Ran a **message trace** in the Exchange admin centre for the time window. INV-1042 → `aoife.murphy@` was **Delivered**. INV-1043 was sent to **`aoife.murphyy@`** (typo) and **Failed** with `550 5.1.10 RESOLVER.ADR.RecipientNotFound`. The NDR returned to the sender is also visible in the trace. |
| **Fix** | Advised the sender of the correct address. Option: add the common misspelling as an alias on Aoife's mailbox. |
| **Verification** | Trace and NDR screenshots attached to the ticket |

![NDR bounce](screenshots/15-ndr-bounce.png)
![NDR how to fix](screenshots/15a-ndr-how-to-fix.png)
![Message trace results](screenshots/16-message-trace-results.png)
![Failed message detail](screenshots/16a-trace-failed-detail.png)

### LL-2003: "Patrick needs to send from accounts@" (cover for annual leave)
| | |
| --- | --- |
| **Investigation** | Confirmed approval from the mailbox owner (Finance Manager). Patrick needs to read *and* send as the team address. |
| **Fix** | Granted **Full Access** (Read and manage) and **Send As** on accounts@. Not *Send on Behalf*, because replies should show only accounts@. |
| **Verification** | Permissions confirmed in Exchange (can take up to 60 minutes to appear in Outlook via automapping). Access review noted for when the cover ends. |

![Delegation added](screenshots/17-accounts-delegation-patrick.png)

### LL-2004: "My mailbox is nearly full" (Aoife Murphy)
| | |
| --- | --- |
| **Investigation** | Checked mailbox usage in the admin centre (Mail → Mailbox storage). Finance must retain mail, so deleting isn't an option. |
| **Fix** | Enabled the **online archive** (included in Business Premium). The default retention policy moves items older than 2 years automatically. |
| **Verification** | Archive status: **Active** |

![Mailbox storage](screenshots/18-aoife-mailbox-storage.png)
![Archive active](screenshots/18a-aoife-archive-active.png)

### LL-2005: "Sean Kelly has left; his manager needs his email" (leaver)
| | |
| --- | --- |
| **Investigation** | HR leaver confirmation received. Goals: remove access immediately, keep the data, stop paying for the licence. |
| **Fix (in this order)** | 1. **Blocked sign-in** and signed out all sessions. 2. **Converted the mailbox to shared** *before* removing the licence (otherwise the mailbox is deleted after 30 days). 3. Gave manager Niamh **Full Access** and set an auto-reply. 4. **Removed him from LIC-BusinessPremium and Sales**, reclaiming the licence. |
| **Verification** | Sign-in blocked · mailbox type **Shared** · licences **6/25** (one reclaimed) |

![Block sign-in](screenshots/19-sean-block-sign-in.png)
![Sign-in blocked (before group removal)](screenshots/19a-sean-sign-in-blocked.png)
![Converted to shared mailbox](screenshots/19b-sean-converted-shared.png)
![Licence reclaimed: 6/25](screenshots/19c-licence-freed.png)

## Troubleshooting I did

| Problem | Diagnosis | Fix |
| --- | --- | --- |
| No **+ Assignments** option on the group's Licences page in Entra | Microsoft has moved group licence management to the Microsoft 365 admin centre (banner on the page) | Billing → Licences → Business Premium → **Assign licences** → selected the group |
| Licences stayed at 1/25 after assigning the group | The group had **0 members**. Separately, group licensing is asynchronous. | Added the 6 users, waited and refreshed, and checked *Errors & Issues* (empty) |
| Some users showed no email address in the group list | Mailboxes are only provisioned after the licence applies | Waited a few minutes. Normal behaviour, no escalation needed. |
| Couldn't find **Rooms & equipment** in the admin centre | Menu moved | Created the room in the **Exchange admin centre → Recipients → Resources** |
| Global Admin got "access required" opening the Finance site | Admin roles manage the service but don't grant **content** access to private Teams sites | Added myself as **site admin** in the SharePoint admin centre (an audited action) |
| Couldn't find *Advanced settings* for folder permissions | New SharePoint UI | Select folder → Details → Manage access → ⚙ Settings → **Go to advanced settings** |
| Message trace times looked an hour out | The trace defaulted to UTC+01:00 | Set the trace time zone to Dublin/London |
| The guest shared a display name with the admin account | Guest invited with the inviter's own name | Noted: guests should have a clear name such as *Agency Contact (Guest)* to avoid impersonation confusion |

## Security considerations

- **Group-based licensing:** no forgotten licences, and leavers release their licence automatically when removed from the group.
- **Unlicensed shared and room mailboxes**, with direct sign-in blocked.
- **Least privilege in SharePoint:** Payroll restricted to owners, resharing disabled, external sharing off for Finance. Verified with *Check Permissions*.
- **Guests scoped** to the single team they need. In production, guest invitations would be restricted to admins and an allow-list of partner domains.
- **Password resets only after identity verification**, with a forced change at first sign-in.
- **Temporary access is reviewed** (LL-2003), and leavers are blocked the same day (LL-2005).
- **Admin access to content** (site admin) is a deliberate, logged action, not a default.
- **MFA** is enforced for admin portals.

## Results

- 7 users licensed through one group, with 2 mailboxes at zero licence cost and 1 licence reclaimed from the leaver.
- Shared and room mailboxes ready for everyday use, with double-booking prevented.
- Department Teams with an external partner, without giving the partner a company account.
- Sensitive payroll files provably restricted.
- Five realistic tickets resolved and documented: password reset, message trace, delegated mailbox access, archive and leaver.

## What I learned / what I'd do in production

- **Microsoft 365 portals change often.** Reading portal banners and Microsoft Learn matters more than memorising clicks.
- **Message trace turns "I didn't get it" into evidence.** The NDR code (`5.x.x` permanent, `4.x.x` temporary) usually points straight to the cause.
- **Order matters for leavers:** convert to shared *before* removing the licence.
- In production I'd add a **custom domain** (e.g. `liffeylogistics.ie`), connect on-premises AD with **Entra Connect** (hybrid identity), and replace security defaults with **Conditional Access** (Project 05).
- **Next:** Entra ID identity and access security: MFA, SSPR (Self-Service Password Reset) and Conditional Access (Project 05).

---

[← Back to portfolio](../README.md)
