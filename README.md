# Factory Management ERP

Private, local-first factory management system for the Makhanpur, Firozabad plant.

## Project status

**Core ERP modules are present on `integration/full-erp`; cross-module source consolidation is in progress on `integration/full-erp-source-consolidation`.** Sales delivery/returns, controlled item classification, Maintenance machine availability and the Production final Quality gate are combined in the consolidation branch. This is source-level integration only; the consolidated build, migrations and tests have not been run, and no production release has occurred. The approved direction is Java 25 + Spring Boot 4.2.0 + Maven for the secured backend API, PostgreSQL for the central database, and Flutter for installed Windows/Android clients. Employee & User Management is the first implementation module. No production application has been released.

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

## Current integration checkpoint

The existing `integration/full-erp` branch contains the implemented core module foundations and earlier integrations: Employee/Admin, Master Data, Purchase, Warehouse, Production, Quality, Maintenance, Sales, Dispatch and the consolidated Flutter POC.

The source-consolidation branch `integration/full-erp-source-consolidation` is based on `feature/sales-delivery-confirmation` and brings together:
- Sales-owned Dispatch Requests, customer delivery confirmation, discrepancy resolution and customer returns through Warehouse and Quality.
- Controlled Master Data item types (`RAW_MATERIAL`, `FINISHED_GOOD`, `SPARE_PART`) enforced at Warehouse issue, Maintenance spare-part issue, finished-box receipt and Dispatch allocation.
- Maintenance breakdown availability checks in Production stage recording.
- Production stage/bundle updates plus final Job Card completion only after full Warehouse box registration and latest Quality approval for every box.

Decision-dependent work remains open: BOM/material requirement mapping and actual reel consumption/wastage capture, Sales specification-to-finished-good SKU mapping, CEO KPI definitions/refresh/permissions, and detailed Sales role/delegate grants. Do not invent these rules.

The consolidation branch is not merged into `integration/full-erp`. Tests, builds and Flyway migrations have not been run for the combined branch under the current CI-credit deferral. No factory database migration or production deployment has occurred. See `docs/handover/full-erp-source-consolidation.md`, `docs/integration/cross-module-integration-contracts.md` and the module handover files.
## Repository structure

```text
apps/
  api/          Java Spring Boot backend (core ERP modules implemented at source level)
  client/       Flutter Windows/Android client (consolidated POC source)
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
