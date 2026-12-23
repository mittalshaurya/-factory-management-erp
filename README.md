# Factory Management ERP

Private, local-first factory management system for the Makhanpur, Firozabad plant.

## Project status

**Requirements, Java backend foundation and first module implementation in progress.** The approved direction is Java 25 + Spring Boot 4.2.0 + Maven for the secured backend API, PostgreSQL for the central database, and Flutter for installed Windows/Android clients. Employee & User Management is the first implementation module. No production application has been released.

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

The initial relational schema and V1 Flyway migration are committed on the feature branch. Flyway remains disabled by default and the migration has not been applied to the user's PostgreSQL 19 database. Verify Flyway/PostgreSQL 19 compatibility and test the migration on a disposable database before enabling it. Hibernate schema auto-creation remains disabled.

## Repository structure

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


## Continuous integration

The Quality branch uses CircleCI via `.circleci/config.yml`. Its pipeline runs the Java 25 API tests against a disposable PostgreSQL 19 service and Flutter 3.50.3 analysis/widget tests plus an Android debug APK build. The Quality and Flutter GitHub Actions workflows are manual-only fallbacks. CircleCI project activation and the first successful run must be verified before CI is considered operational.
