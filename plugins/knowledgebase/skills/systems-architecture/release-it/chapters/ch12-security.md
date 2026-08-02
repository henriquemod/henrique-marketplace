# Chapter 12: Security

## Core Idea
A deliberately narrow chapter: only the security topics sitting at the intersection of software architecture, operations, and security — running with least privilege and protecting configured passwords.

## Frameworks Introduced

- **The Principle of Least Privilege** — a process gets the lowest privilege level needed for its task; for application software that never includes root (UNIX/Linux) or Administrator (Windows).
  - When to use: every application deployment.
  - How:
    1. Run each major application as its own dedicated user; the "apache" user should have no access to the "websphere" user's resources — containment when one app is compromised.
    2. The only thing a UNIX app might need root for is binding a port below 1024. Behind a load balancer, use any port ≥1024 and let only the load balancer own port 80. If you truly must listen on 80 directly, do what Apache does: privilege separation — open the socket as root, then irreversibly downgrade to the configured user.
  - Why it works / failure mode: root-level software is automatically a cracker target, and any vulnerability in it is automatically critical. Once root is compromised, the only way to trust the server again is reformat and reinstall — for horizontally scaled apps, possibly the whole cluster.

- **Configured Passwords** — passwords are the Achilles heel of application security: nobody can type them at every server start, so they live in files, and any file-borne password is vulnerable.
  - How:
    1. Keep production database passwords in their own files, separate from all other configuration — and never under the software's installation directory (ops teams zip whole install trees and ship them to development for analysis).
    2. Make password files readable only by the application user. With privilege separation, files can be root-owned and read before downgrading.
    3. Beware memory dumps: UNIX core files and Windows blue-screen dumps contain in-memory passwords. Disable core dumps on production applications; ensure the Windows registry "feature" that lets a keystroke force a crashdump is off (a dump reading "the end-user manually generated the crashdump" means you are under attack).
    4. Password vaulting (encrypted files) reduces the problem to securing one encryption key — helpful, but not a complete solution by itself.
    5. File permissions are easily and inadvertently changed, so monitor the vital files with intrusion detection (Tripwire / Open Source Tripwire).
  - Why it matters: a password to a customer database is worth thousands of dollars to an attacker and can cost thousands more in bad publicity or extortion. Modern equivalent: secrets managers (Vault, cloud KMS/secret stores) — the separation, least-access, and don't-leak-via-dumps principles carry over intact.

## Anti-patterns
- **Software that requires running as root/Administrator**: an automatic attack target; not "data center ready" (the Windows box left logged in as Administrator for weeks because a package couldn't run as a service).
- **Passwords inside the installation directory**: shipped to dev in support zips, overwritten by upgrades.
- **Passwords held in memory + core dumps enabled**: an attacker who can provoke a dump and read the filesystem gets the credentials.

## Key Takeaways
1. Never run application software as root/Administrator; one OS user per major application.
2. Behind a load balancer there is no reason to bind a privileged port; otherwise use privilege separation and drop root immediately after binding.
3. Isolate production passwords in their own, owner-only-readable files outside the install tree; vault them; watch their permissions with intrusion detection; disable core dumps.

## Connects To
- **Ch 11 (Networking)**: the administrative network complements least privilege as containment.
- **Ch 13 (Load Balancing, Section 13.3)**: what makes the ≥1024-port strategy possible.
- **Ch 14 (Configuration Files)**: the file-hygiene rules for passwords extend to all production configuration.
