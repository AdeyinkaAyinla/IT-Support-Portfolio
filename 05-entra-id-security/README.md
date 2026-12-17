# Project 05: Entra ID Identity and Access Security

**Level:** L2 · **Status:** ✅ Complete · **Built:** December 2026

> 🎥 Demo video: *coming soon*

## Scenario

An audit of **Liffey Logistics Ltd** (the Microsoft 365 tenant from [Project 04](../04-m365-administration/)) found three problems:
1. Staff sign in with **passwords only**.
2. "Forgot my password" calls are clogging the helpdesk.
3. Anyone can sign in **from anywhere, with any app**, including legacy protocols that can't do MFA.

I was asked to fix all three **without locking anyone out**, using Microsoft Entra ID (included in Business Premium as Entra ID P1).

## Skills demonstrated

Microsoft Entra ID · emergency-access (break-glass) accounts · authentication methods policy · Microsoft Authenticator with number matching · SSPR (Self-Service Password Reset) · Security Defaults vs Conditional Access · Conditional Access policy design · named locations · Report-only mode · What If tool · sign-in log investigation and error codes · MFA re-registration for a lost device · session revocation · least privilege and Zero Trust

## Design

| Policy | Users | Resources | Condition | Control |
| --- | --- | --- | --- | --- |
| **CA01** – Require MFA for admins | Admin directory roles (Global, Exchange, SharePoint, User, Helpdesk) | All resources | – | Require MFA |
| **CA02** – Require MFA for all users | All users | All resources | – | Require MFA |
| **CA03** – Block legacy authentication | All users | All resources | Client apps: Exchange ActiveSync and other clients | Block |
| **CA04** – Block sign-ins outside Ireland | All users | All resources | Locations: include **any**, exclude **Ireland** (named location) | Block |

**Every policy excludes the break-glass account.** Policies were built in **Report-only**, verified, then switched **On**.

**Authentication methods:** Microsoft Authenticator (number matching, app name and location shown), Passkey (FIDO2), Temporary Access Pass, software OATH and Email OTP enabled. **SMS and voice call disabled** (vulnerable to SIM swapping and interception).

**SSPR:** enabled for the `LIC-BusinessPremium` group (all licensed staff), **2 methods required**, registration enforced at sign-in, users notified on every reset, admins notified when another admin resets.

## Steps

### 1. Break-glass emergency-access account
Created `breakglass01`: **cloud-only Global Administrator**, **no licence**, removed from the org-wide group, MFA registered, a 20+ character password stored in a password vault, and **excluded from every Conditional Access policy**. If a policy ever locks out the normal admins, this account is the way back in.

![Break-glass account with Global Administrator](screenshots/01-breakglass-global-admin.png)

### 2. Authentication methods policy
![Authentication methods policy](screenshots/02-auth-methods-policy.png)

### 3. Self-Service Password Reset
![SSPR enabled for the licensed staff group](screenshots/03-sspr-enabled-selected-group.png)
![SSPR methods: 2 required, security questions off (retiring March 2027)](screenshots/03a-sspr-methods-required.png)
![SSPR notifications](screenshots/03b-sspr-notifications.png)

### 4. Security Defaults off, Conditional Access policies built in Report-only
Security Defaults had to be disabled before Conditional Access could be used. Microsoft's own **managed baseline policies** (MFA for all users and admins, block legacy authentication) were already active, so there was no MFA gap during the change.

![Conditional Access activated](screenshots/04-ca-policies-activated.png)
![Policies in Report-only](screenshots/05-ca-policies-report-only.png)

### 5. Test with the What If tool
| Test | Expected | Result |
| --- | --- | --- |
| Aoife, Exchange Online, no foreign location | CA02 applies (MFA) | ✅ |
| Aoife from the **United States** (8.8.8.8) | CA02 **and CA04 (Block)** apply | ✅ |
| **Break Glass Admin** from the United States | CA01–CA04 do **not** apply (excluded) | ✅ |

![What If: Aoife, MFA](screenshots/06-whatif-aoife-mfa.png)
![What If: Aoife abroad is blocked](screenshots/06a-whatif-aoife-abroad.png)
![What If: break-glass](screenshots/06b-whatif-breakglass.png)
![Break-glass excluded (reason: Users and groups)](screenshots/06c-breakglass-excluded-reasons.png)

### 6. Check real sign-ins before enforcing
Report-only results in the sign-in logs showed what each policy **would** have done to real sign-ins. One entry showed **CA04 would have blocked the admin** (see Troubleshooting). After investigating, a fresh sign-in confirmed every policy behaved correctly:

![Report-only: CA04 would block](screenshots/07a-report-only-ca04-would-block.png)
![Sign-in location: IE, Ireland named location matched (IP blurred)](screenshots/07-signin-log-location.png)
![Fresh sign-in: all results correct](screenshots/07b-report-only-all-correct.png)

### 7. Enforce
Switched the policies **On** one at a time, lowest risk first: CA03, CA01, CA02, CA04.

![CA01–CA04 On](screenshots/07c-ca-policies-on.png)

### 8. Live user tests
**MFA enforced:** Aoife signed in with her password and was forced to register Authenticator before going any further.

![MFA registration prompt](screenshots/08-aoife-mfa-registration-prompt.png)
![Authenticator added](screenshots/08a-aoife-authenticator-added.png)

**SSPR:** Aoife reset her own password at `aka.ms/sspr`, verified by an Authenticator notification. No helpdesk ticket was needed.

![SSPR success](screenshots/08b-sspr-success.png)

## Helpdesk tickets

### LL-3001: "I lost my phone and can't approve sign-ins" (Aoife Murphy)
| | |
| --- | --- |
| **Investigation** | Verified the user's identity by call-back. Her only MFA method was Microsoft Authenticator on the lost device. |
| **Fix** | **Signed out all sessions** (Microsoft 365 admin centre), so tokens on the lost phone stop working. **Deleted the lost device's Authenticator method** and **required MFA re-registration** (Entra → Authentication methods). |
| **Verification** | The user signed in and was prompted to register again; re-registered on the "new" device with number matching. |
| **Production note** | Issue a **Temporary Access Pass** (enabled in this tenant) so the user can sign in once and set up the new device without needing the old one. |

![Methods before](screenshots/09-aoife-methods-before.png)
![Sessions revoked](screenshots/09a-aoife-sign-out-sessions.png)
![Methods cleared](screenshots/09b-aoife-methods-cleared.png)
![Re-registration with number matching](screenshots/09c-aoife-reregister-number-matching.png)

### LL-3002: "I can't sign in" (Ciaran Walsh)
| | |
| --- | --- |
| **Investigation** | Entra sign-in logs showed repeated **Failure** entries with error **50126**: *invalid username or password*. Single-factor stage, so no Conditional Access policy was involved. |
| **Fix** | Wrong password, not a block or lockout. Directed the user to SSPR (`aka.ms/sspr`) once MFA is registered, or reset after identity verification. Warned that repeated failures trigger smart lockout. |
| **Verification** | Error code and failure reason documented on the ticket |

![Wrong password](screenshots/10-ciaran-wrong-password.png)
![Sign-in failures](screenshots/10a-ciaran-signin-failures.png)
![Error 50126](screenshots/10b-ciaran-error-50126.png)

### Sign-in error code reference
| Code | Meaning | First action |
| --- | --- | --- |
| **50126** | Wrong username or password | SSPR or verified reset |
| **50053** | Account locked (smart lockout) | Wait or investigate for an attack |
| **53003** | Blocked by Conditional Access | Check which policy and condition matched |
| **50074 / 50076** | MFA required but not completed | Check the user's registered methods |
| **50057** | Account disabled | Confirm with HR or the manager |

## Troubleshooting I did

| Problem | Diagnosis | Fix |
| --- | --- | --- |
| Couldn't create Conditional Access policies | **Security Defaults** was on; the two can't run together | Disabled Security Defaults (reason: "using Conditional Access") and confirmed Microsoft-managed baseline policies kept MFA in place |
| SSPR methods list had moved | SSPR now uses the unified **Authentication methods policy**; only security questions (retiring March 2027) remain on the SSPR page | Configured methods centrally under Authentication methods → Policies |
| What If showed **CA02 not applying** to Aoife | *Target resources* was set to **"All agent resources"** (AI agent identities only, new in 2026) instead of **All resources** | Changed it to *Resources → All resources*, checked all four policies, and re-tested |
| What If wouldn't run ("Device platform / Client app required") | The tool didn't register drop-down choices after *Reset*, and IP and Country must both be set and map together | Reloaded the page and re-entered fields in order; used 8.8.8.8 + United States for the abroad test |
| Report-only showed **CA04 would block the admin's own sign-in** | The sign-in location was **Leixlip, IE** with the Ireland named location matched, and the final CA04 configuration was correct; the entry dated from while the policies were still being edited | Generated a **fresh** sign-in: CA04 *Not applied*. Only then switched it On. **Report-only prevented a possible admin lockout.** |
| A new sign-in didn't appear in the logs | Outlook reused an existing session token (**non-interactive** sign-in), and logs take 5–15 minutes | Checked the non-interactive tab; used a private window for a genuine interactive sign-in |
| A Global Admin got "access required" opening a private Team's site (Project 04) | Admin roles manage the service but don't grant content access | Granted site admin deliberately; it's an audited action |

## Security considerations

- **Zero Trust:** every sign-in is verified (MFA), legacy protocols that bypass MFA are blocked, and access from outside Ireland is denied.
- **Phishing-resistant direction:** Authenticator number matching defeats **MFA fatigue** (push-bombing). Passkeys (FIDO2) are enabled for a future passwordless rollout. SMS and voice are disabled.
- **Break-glass** is excluded from Conditional Access but protected by MFA and a vaulted credential. In production, its sign-ins would trigger an **alert**.
- **Safe change management:** Report-only first, then What If, then real sign-in log review, then enforcement one policy at a time.
- **SSPR** reduces helpdesk load without weakening security: every reset is MFA-verified, and the user is notified.
- **Lost devices:** methods removed and sessions revoked, so a stolen phone can't keep access.

## Results

- MFA enforced for **all users and admins**, with Authenticator number matching.
- **Legacy authentication blocked**, and **sign-ins from outside Ireland blocked**.
- Staff can **reset their own passwords** securely, any time.
- Rollout completed with **no lockouts**, thanks to Report-only testing that caught a potential problem before enforcement.

## What I learned / what I'd do in production

- **Report-only mode is not optional.** It showed a policy would have blocked the admin before it went live.
- **Read the "will not apply" reasons.** What If names the exact condition that didn't match.
- **Include vs exclude matters:** to block everywhere *except* Ireland, include *any location* and exclude *Ireland*.
- In production I'd **pilot each policy on a small group first**, add a **travel exception group** for CA04, require **phishing-resistant MFA (passkeys)** for admins via **authentication strengths**, add **device compliance** (Project 06) and set up **break-glass sign-in alerts** with Log Analytics.
- **Next:** Intune endpoint and mobile device management (Project 06).

---

[← Back to portfolio](../README.md)
