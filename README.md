# Factory Management ERP

Private, local-first factory management system for the Makhanpur, Firozabad plant.

## Project status

**Repository bootstrap / requirements-to-build preparation.** No production application code has been implemented yet. The approved requirements, process decisions, source-form inventory and acceptance checks are documented below. Technical choices are working defaults and remain subject to the proof-of-concept gates in `docs/architecture/technology-decisions.md`.

## What the system is for

A secure ERP for day-to-day factory operations across Sales, Purchases, Warehouse, Production, Quality, Maintenance and Dispatch. Employees use installed Windows and Android clients. Factory operations must continue over the factory LAN when the internet is unavailable. Admin and CEO remote access, plus a separately synchronised Gurgaon copy, are required.

## Start here

1. [`AGENTS.md`](AGENTS.md) — instructions for AI and human contributors.
2. [`docs/project/project-overview.md`](docs/project/project-overview.md) — purpose, scope and module map.
3. [`docs/requirements/approved-baseline.md`](docs/requirements/approved-baseline.md) — approved operating rules.
4. [`docs/requirements/quality-form-inventory.md`](docs/requirements/quality-form-inventory.md) — digital mapping of the actual Excel quality forms.
5. [`docs/architecture/system-overview.md`](docs/architecture/system-overview.md) — proposed system boundaries and data flow.
6. [`docs/architecture/technology-decisions.md`](docs/architecture/technology-decisions.md) — selected working direction and proof gates.
7. [`docs/testing/acceptance-matrix.md`](docs/testing/acceptance-matrix.md) — required acceptance checks; none are marked as passed yet.
8. [`docs/plans/initial-release-roadmap.md`](docs/plans/initial-release-roadmap.md) — suggested implementation order.
9. [`docs/testing/technical-poc-report.md`](docs/testing/technical-poc-report.md) — first backend/API POC and its test limitations.

## Current working technology direction

- Database: PostgreSQL (preferred; proof-of-concept required; MySQL is fallback).
- Backend: Python with FastAPI, exposed through a secured API.
- Installed clients: Flutter targeting Windows and Android.
- Hosting: factory-local Linux LTS server, LAN-first; VPN/HTTPS remote access.

These are approved working defaults, not proof that the stack has been tested or deployed. See the technology decision log before adding dependencies or creating schemas.

## Repository structure

```text
apps/
  api/          Backend application and disposable POC
  client/       Flutter Windows/Android client (not implemented)
docs/
  architecture/ System design and technical decisions
  plans/        Delivery roadmap
  project/      Project purpose and status
  requirements/ Approved workflows and source-form mapping
  testing/      Acceptance and technical POC reports
infra/          Local server, networking, backup and deployment notes
scripts/        Safe developer utilities
```

## Technical proof of concept

The first disposable FastAPI/SQLAlchemy API round-trip experiment passes eight automated tests and a Uvicorn loopback smoke test. It uses only an in-memory SQLite test database; it is not a PostgreSQL integration test or a production schema. PostgreSQL server behaviour, Flutter Windows/Android builds, real printers/scanners, encrypted offline storage and restore/failover still need dedicated environments and evidence. Read the full [technical POC report](docs/testing/technical-poc-report.md).

## Development status

The technical proof of concept must cover database access, Windows/Android client packaging, printing, QR scanning, offline outbox behaviour, replication and backup/restore. Do not build production workflows on an unverified assumption.

## Canonical project record

The canonical requirements and decisions live in the existing Notion page: [Factory Management Software — Requirements & Decisions](https://app.notion.com/p/4300e3530bda81fc8351df687153e3aa).
The Factory ERP Development Workflow is recorded in Notion: [Factory ERP Development Workflow](https://app.notion.com/p/4300e3530bda815ebdf3fe3e67d5822f).

## Security

Never commit credentials, API keys, private certificates, database dumps, customer/employee personal data, live production records or unredacted backups. See [`SECURITY.md`](SECURITY.md).
