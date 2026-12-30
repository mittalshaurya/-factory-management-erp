# Factory Management ERP

Private, local-first factory management system for the Makhanpur, Firozabad plant.

## Current project status — 2026-12-26

- **Backend source development:** 100% of the currently defined operational ERP backend source scope is implemented on `integration/full-erp-source-consolidation`. This is a source-code completion checkpoint only.
- **Verification:** The consolidated branch has not completed its full post-consolidation test/build/CI pass. Newer source changes and Flyway migrations remain unverified as a complete release unit.
- **Database:** No consolidated-branch Flyway migration has been applied to a user or production database.
- **Deployment:** No production merge, deployment, factory/Gurgaon activation or live synchronisation has occurred.
- **Flutter production client:** Separate work exists on `feature/production-flutter-client`; it is intentionally paused and is not part of this backend status.
- **Release readiness:** Not production-ready. Environment provisioning, security configuration, backups/recovery, hardware checks and acceptance evidence remain open.

See `docs/handover/full-erp-source-consolidation.md` for the source-completion boundary and `docs/testing/acceptance-matrix.md` for checks that must be evidenced before release.

## What the system is for

A secure ERP for Sales, Purchases, Warehouse, Production, Quality, Maintenance, Dispatch, Employees & Users and authorised Management oversight. Employees use installed Windows and Android clients. Factory operations must continue over the factory LAN when internet connectivity is unavailable. Secure remote access and a separately synchronised Gurgaon copy are required.

## Approved technology and architecture

- Backend: Java 25 LTS, Spring Boot 4.2.0, Maven.
- Database: PostgreSQL 19.
- API boundary: secured REST API; clients never connect directly to PostgreSQL.
- Client target: installed Windows and Android applications.
- Factory hosting: local Linux LTS server, LAN-first.
- Remote access: secured VPN/HTTPS; database is never exposed publicly.
- Off-site copy: encrypted asynchronous one-way factory-to-Gurgaon standby/read copy. Factory remains the sole write-primary; failover is deliberate, not automatic split-brain.

The earlier Python/FastAPI proof-of-concept is historical evidence, not the production backend direction. Technology choices and approved architecture are recorded in `docs/architecture/technology-decisions.md`.

## Implemented backend source areas

The consolidated source includes:

- Employee accounts, roles, departments, attendance, QR identity, wage preview and audit history.
- Master data, suppliers, purchase orders, goods receipts and procurement-rate capture.
- Sales customers, versioned Box Specifications, generated order numbering, confirmation/reconfirmation, amendments, Production review, dispatch requests, delivery confirmation, returns and cancellation disposition.
- Warehouse stock ledger, reel identity, inward/issue/return, reservations, transfers, stocktakes, finished-box storage/allocation and customer-return handling.
- Production job cards, stage/WIP tracking, bundles, rework, material planning/issue reconciliation, actual consumption/wastage, unused-material returns, machine availability and Quality-gated completion.
- Quality reports/forms, inward and finished-box inspection, findings, special-attention review and cross-module dispositions.
- Maintenance breakdowns, machine registry/QR, preventive maintenance, spare parts, tests and encrypted attachments.
- Dispatch shipment lifecycle, Warehouse allocation, Quality PDI, loading/factory exit, approvals, transporter/vehicle/driver masters and delivery updates.
- Admin/CEO read-only operations and commercial summaries, module-scoped manager roles, audit events, and factory-to-Gurgaon replication source.

Important workflow boundaries remain separate: Box Quality Management, Finished Box Storage Management and Dispatch Management are not collapsed into one workflow. CEO access is read-only. Department-manager permissions remain module-scoped; no employee accounts are automatically assigned new roles.

## Repository map

- `apps/api/` — Java Spring Boot backend and Flyway migrations.
- `apps/client/` — separate production Flutter client work (paused; not yet API-integrated).
- `poc/flutter-client/` — existing disposable Flutter proof of concept; retained separately.
- `docs/requirements/` — approved baseline.
- `docs/architecture/` — system and technology decisions.
- `docs/modules/` and `docs/integration/` — module designs and cross-module contracts.
- `docs/handover/` — implementation handovers and source checkpoints.
- `docs/testing/` — acceptance matrix and test evidence.
- `infra/` — deployment and recovery planning.

## Safe development commands

From the repository root:

```bash
./mvnw -f apps/api/pom.xml clean test
```

On Windows PowerShell:

```powershell
.mvnw.cmd -f .\apps\api\pom.xml clean test
```

The API health endpoint is `GET /api/health`. Other endpoints require authenticated, authorised access. See `apps/api/README.md` for login, bootstrap and API details. Do not bootstrap an administrator or apply migrations against a live database without the documented review and backup gates.

## Continuous integration

GitHub Actions is the sole repository CI provider. The workflow at `.github/workflows/erp-ci.yml` runs on pushes, pull requests and manual dispatches. It checks the Java 25 API against disposable PostgreSQL 19, runs Flutter analysis/tests and builds the Android debug APK, and runs Flutter analysis/tests plus a Windows debug build. Test reports and build artifacts are retained by GitHub Actions when produced.

CircleCI configuration has been removed from this branch. Historical CircleCI status checks are not evidence of current GitHub Actions results; use the workflow runs under the GitHub Actions tab for current verification.

## Verification and release gates

- Run the complete Maven unit/integration suite against a disposable PostgreSQL 19 database.
- Apply all Flyway migrations to a fresh disposable PostgreSQL 19 database; verify repeat-run idempotency and migration ordering.
- Exercise module permissions, audit events, cross-module transactions, stock invariants, approval gates and failure/rollback paths.
- Verify factory-to-Gurgaon outbox/inbox delivery, attachment-before-metadata ordering, replay idempotency and replica write protection.
- Complete infrastructure provisioning, HTTPS/VPN, least-privilege database grants, secret/key provisioning, backup/restore and deliberate failover drills.
- Complete installed-client, scanner, camera, printing, offline and physical-device checks before client release.
- Keep every acceptance item unchecked until its test or operational evidence exists.

No migration, deployment, failover or live sync activation is authorised by this README.
