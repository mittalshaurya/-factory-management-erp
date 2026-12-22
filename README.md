# Factory Management ERP

Private, local-first factory management system for the Makhanpur, Firozabad plant.

## Project status

**Phase 1 completed at automated POC level; Phase 2 Master Data foundation implemented; Purchases and Warehouse are being developed on parallel feature branches.** The approved direction is Java 25 + Spring Boot 4.2.0 + Maven for the secured backend API, PostgreSQL for the central database, and Flutter for installed Windows/Android clients. Employee & User Management is the first implementation module. No production application has been released.

## What the system is for

A secure ERP for factory operations across Sales, Purchases, Warehouse, Production, Quality, Maintenance and Dispatch. Employees use installed Windows and Android clients. Factory operations must continue over the factory LAN when the internet is unavailable. Admin and CEO remote access, plus a separately synchronised Gurgaon copy, are required.

## Start here

1. `AGENTS.md` — instructions for AI and human contributors.
2. `docs/project/project-overview.md` — purpose, scope and module map.
3. `docs/requirements/approved-baseline.md` — approved operating rules and current Employee Management scope.
4. `docs/architecture/system-overview.md` — system boundaries and data flow.
5. `docs/architecture/technology-decisions.md` — approved Java backend direction and proof gates.
6. `docs/modules/employee-user-management-design.md` — existing-system review, module scope, implementation status and V1 migration safeguards.
7. `docs/testing/acceptance-matrix.md` — acceptance checks.
8. `docs/plans/initial-release-roadmap.md` — implementation order.

## Approved technology direction

- Backend: Java 25 LTS, Spring Boot 4.2.0, Maven.
- Database: PostgreSQL 19 for the local development/test instance.
- Backend boundary: secured REST API; clients do not connect directly to PostgreSQL.
- Clients: Flutter for installed Windows and Android applications.
- Hosting: factory-local Linux LTS server, LAN-first; VPN/HTTPS remote access.
- Off-site copy: encrypted asynchronous Gurgaon standby/copy; separate backup and deliberate failover design.

The earlier Python/FastAPI proof-of-concept branch is retained as historical test evidence only and is not the production backend direction. See the technology decision log.

## First module

Employee & User Management retains the useful basic level of the existing employee system: employee records, individual accounts, roles/departments, archive/restore, basic attendance, daily-wage preview and QR handling. A printable employment document is gated on an approved company template. The legacy Aadhaar field and static contract wording are not carried forward by default.

The Employee & User Management POC has passed its Java API CI plus Windows and Android analysis, test, debug-build and artifact-upload workflows. Remaining gates include production-client adoption, real-device/hardware checks, offline sync/recovery, approved contract template and Hindi PDF font support. The V1 migration remains disabled by default and has not been applied to the user's local database.

## Current Phase 2 progress\n\nThe Admin-controlled Master Data foundation is implemented on `feature/master-data-warehouse-foundation`: units of measure, item masters, item-specific conversions and storage locations. V2 migration and API tests passed on disposable PostgreSQL 19; Flutter POC analysis, widget/API tests and Windows debug build passed, with Android build verification tracked in the workflow run. It uses Admin-only `master:read` and `master:write` permissions. No factory-specific units, items, conversion factors, locations or opening quantities are seeded. Flyway remains disabled by default and no local database migration has been performed. See `docs/handover/master-data-warehouse.md`. The Warehouse raw-material stock-ledger schema and independent movement/stocktake APIs are now implemented on the same branch, with Admin-only access and a Flutter POC screen. Purchases/Quality/Production integration and CI verification remain open; see `docs/handover/warehouse-stock-ledger.md`.\n\n## Repository structure

```text
apps/
  api/          Java Spring Boot backend (Employee & User Management in progress)
  client/       Flutter Windows/Android client (later implementation)
docs/
  architecture/
  modules/
  plans/
  project/
  requirements/
  testing/
infra/
scripts/
```

## Security

Never commit credentials, API keys, private certificates, database dumps, customer/employee personal data, live production records or unredacted backups. Never put database passwords or signing secrets in `application.properties`, source code or Notion. Use environment variables or an approved secret store.
