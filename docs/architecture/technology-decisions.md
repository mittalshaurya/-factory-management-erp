# Technology decisions and proof gates

## Earlier working direction — 2026-12-14

The initial proof-of-concept direction was PostgreSQL, Python/FastAPI and Flutter. The Python proof-of-concept branch is retained as historical test evidence only. It is not the future production backend baseline.

## Backend decision approved on 2026-12-17

| Area | Approved direction | Notes |
|---|---|---|
| Backend language | Java 25 LTS | Replaces Python for future backend implementation. |
| Backend framework | Spring Boot 4.2.0 | Secured REST API, modular monolith initially. |
| Build | Maven | Maven Wrapper is preferred for reproducible project builds. |
| Database | PostgreSQL 19 (local test instance) | One central database; schema/migration design still needs explicit approval. |
| Client | Flutter for Windows and Android | Installed clients remain required; client implementation may follow the API module. |
| Factory server | Linux LTS | Local-first factory deployment remains the architecture direction. |
| Remote access | VPN/secure overlay + HTTPS, MFA for privileged remote access | Never expose PostgreSQL publicly. |
| Off-site copy | Encrypted asynchronous Gurgaon standby/copy | Distinct from independent backup; failover must prevent split-brain. |

Spring Boot dependencies selected for the initial project: Spring Web, Spring Security, Spring Data JPA, PostgreSQL Driver, Validation and Flyway Migration. Additional dependencies require a concrete need and current compatibility review.

## Proof and release gates

1. Spring Boot API compiles and tests pass on Java 25.
2. PostgreSQL connection, versioned migrations, transaction rollback, constraints, backup and restore are verified.
3. API authentication, authorisation, audit and input validation tests pass.
4. Flutter Windows and Android: secure sign-in, packaging, QR handling, printer output, offline queue and accessibility.
5. Offline scenarios: internet loss; LAN/server loss; reconnect; duplicate event prevention; conflict queue.
6. Recovery: encrypted off-site copy, monitoring, tested restore and deliberate failover without split-brain.
7. Security: MFA for privileged remote accounts, TLS/VPN, no public database port, session/token revocation and role tests.

Do not call technology validation complete until relevant checks are actually run and their evidence is recorded.

## Deliberately not selected

- Browser-only ERP: conflicts with installed Windows/Android client requirement.
- Cloud-only database/app: conflicts with factory LAN operation during internet outages.
- Direct client-to-database access: violates the approved security boundary.
- Vercel-hosted production backend: not the default because the system must run on the factory LAN independent of internet.
- Fixed server SKU/network spend: wait for actual users, devices, attachment volume, workload and recovery objectives.
- Fixed table count: the Miro “15 tables” is an early concept, not an approved schema.
