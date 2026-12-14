# Factory ERP Repository Bootstrap Design

## Intent

Create the controlled starting point for implementing the factory's local-first ERP. The repository should keep source code, tests, technical decisions and durable project documentation in one version-controlled location, while Notion remains the canonical user-owned requirements and shared-memory record.

## Goals

- Private source repository, clean structure and contributor/agent rules.
- Preserve approved operating workflows and real Quality form fields.
- Separate decisions from implementation assumptions and verification results.
- Provide testable acceptance criteria and an implementation sequence.
- Avoid committing credentials, secrets or live factory data.

## Non-goals

- No production application features, database schema or migration in this bootstrap.
- No server procurement, remote deployment or production data import.
- No changes to approved scope or permissions.

## Approaches considered

1. **GitHub-first remote repository:** preferred final home because connected GitHub tools can manage files, branches, issues and pull requests; however the current connector does not expose repository creation.
2. **Local repository starter then publish:** selected for this bootstrap because it creates useful, inspectable files now without pretending the remote creation API exists. Publish to a private GitHub repository once its empty remote is created.
3. **Vercel-hosted code/project:** rejected as the primary repository/hosting route because the factory system must operate locally over the LAN and cannot depend on public cloud hosting.

## Working technology direction

PostgreSQL + Python/FastAPI + Flutter (Windows/Android) + Linux LTS factory server, all subject to the recorded proof-of-concept gates. The local factory server is the write primary; remote access is through VPN/HTTPS; Gurgaon holds an encrypted asynchronous copy/standby.

## Constraints

- Existing factory workflows and Excel Quality forms are authoritative.
- The 15-table Miro schema and browser-only/login-per-department-lead design are not approved.
- No real data, credentials or secrets in the repository.
- No production code until an implementation plan and test-first workflow are followed.

## Deferred decisions

Actual user/device count, named roles/delegates, live item/customer/supplier/machine/location masters, opening stocktake, Quality standards/tolerances, network metrics, RPO/RTO and proof-of-concept outcomes.
