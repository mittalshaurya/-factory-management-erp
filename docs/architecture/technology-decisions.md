# Technology decisions and proof gates

## Working direction approved on 2026-12-14

| Area | Working choice | Why | Proof gate |
|---|---|---|---|
| Database | PostgreSQL | Strong relational integrity, transactions, constraints, backup/replication options | Measure LAN workload; test restore, replication, connection management and admin support |
| Backend | Python + FastAPI REST API | Clear service boundary and typed API | Verify authentication, API tests, migration tooling, file handling and Windows/Linux deployment |
| Client | Flutter for Windows and Android | Shared installed-client codebase for two approved platforms | Test packaging, camera/QR scan, printer integration, local outbox and accessibility |
| Factory server | Linux LTS | Modest, supportable local server | Confirm driver/hardware support, patching and recovery procedures |
| Remote access | VPN/secure overlay + HTTPS, MFA | Avoid public exposure of the database; provide Gurgaon access | Demonstrate revocation, remote login, access logs and network outage behaviour |
| Off-site copy | Encrypted asynchronous Gurgaon standby/copy | Separate recovery copy without making factory dependent on internet | Test replication lag, failover fencing, conflict handling and restore |

These choices are working defaults, not tested deployments. MySQL remains a fallback if the PostgreSQL proof-of-concept reveals a concrete material advantage.

## Deliberately not selected

- Browser-only ERP: conflicts with installed Windows/Android client requirement.
- Cloud-only database/app: conflicts with factory LAN operation during internet outages.
- Direct client-to-database access: violates the approved security boundary.
- Vercel-hosted production backend: not the default because the system must run on the factory LAN independent of internet. Vercel tools may still be useful for documentation or auxiliary web assets where appropriate, not as the factory database host.
- Fixed server SKU/network spend: wait for actual users, devices, attachment volume, workload and recovery objectives.
- Fixed table count: the Miro “15 tables” is an early concept, not an approved schema.

## Proof-of-concept checklist

1. PostgreSQL on a local Linux test server: schema migration, transactions, backup, restore and async replica.
2. FastAPI service on the local network: auth, API authorisation, uploads and audit event capture.
3. Flutter Windows and Android: install/update, secure sign-in, QR scan, printer output and local encrypted queue.
4. Offline scenarios: internet loss; LAN/server loss; reconnect; duplicate event prevention; conflict queue.
5. Recovery: encrypted off-site copy, replica monitoring, tested restore and deliberate failover without split-brain.
6. Security: MFA for privileged remote accounts, TLS/VPN, no public database port, revocation and role tests.

Do not call the technology proof complete until these checks are actually run and their results recorded.
