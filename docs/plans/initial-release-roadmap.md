# Initial-release implementation roadmap

Build and validate in dependency order, not as parallel disconnected screens.

## Phase 0 — Repository and technical proof of concept

- Maintain the private GitHub repository and protected main branch.
- Validate Java 25, Spring Boot 4.2.0, Maven and PostgreSQL 19 for the backend direction.
- Preserve the Python/FastAPI proof-of-concept branch as historical test evidence only; do not extend it as the production backend.
- Verify local server networking, remote-access architecture, backup restore and QR/printing.
- Record versions, commands, test results and any technology decision changes.

**Exit:** reproducible development setup, passing backend compile/tests and written technical decision log. Production deployment and production schema creation remain separately gated.

## Phase 1 — Employee & User Management foundation (automated POC complete; production gates remain)

- Employee master: create, view, search, update, archive and restore.
- Individual user accounts, role and department assignment, secure login and account disable/reset.
- Backend permission enforcement and auditable before/after changes.
- Basic attendance: Present, Absent, Paid Leave and Half Day.
- Basic daily-wage preview using effective-dated daily rates and attendance.
- Employee QR generation, viewing, printing and revocation.
- Printable employment document only after a company-approved template is available.

**Current evidence (2026-12-19):** the Java API, JPA model, V1 migration, authentication/security flow, employee/account/attendance/wage/QR/audit endpoints and Admin summary are committed on `feature/employee-user-management-java`. Disposable PostgreSQL 19.0 migration test passed in CI run #54. Employee & User Management passed 6 PostgreSQL-backed integration tests plus 5 wage-calculation unit tests in CI run #65 (12 total tests including the migration test; 0 failures, 0 errors, 0 skipped). The integration tests cover employee permission boundaries, account disable/reset session invalidation, forced password change, archive/restore side-effects, attendance uniqueness and transactional rollback. Flyway 12.11.0 warns PostgreSQL 19 is newer than its latest verified version (18), so this is project-level compatibility evidence rather than vendor certification. The user's local database has not been migrated and Flyway remains disabled by default.

**Client status (2026-12-19):** a source-only Flutter POC has been added under `poc/flutter-client/`, separate from the production client. The user selected an external USB handheld scanner for Windows; USB HID keyboard-wedge mode with Enter/CR suffix is the implementation candidate to verify against the actual scanner model. Android camera scanning is implemented in the POC with `mobile_scanner 7.5.1`. Flutter CI run [#4](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50464096901) completed successfully for both Windows and Android: each CI job passed four tests; Windows built a debug executable and Android built a debug APK. The Windows native test verified SQLite3MultipleCiphers encrypted read/write and rejection of unkeyed/wrong-key reads. Android Flutter tests ran on Linux (not an Android device); Android Keystore runtime testing remains open. PDF default Helvetica reported no Unicode support; Hindi PDF output needs an embedded Unicode font. The Windows batch-launch issue and raw Enter widget-test simulation issue were corrected; physical HID Enter/CR still requires the actual scanner. Corrected run [#7](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50465463774) passed Windows (4 tests + debug build); Android is still active. Workflow run #8 splits dependency resolution, tests, platform build and artifact upload, and retains successful Windows/Android debug artifacts for seven days to support device testing. Physical USB scanner, Android phone, printer, offline/outbox behaviour, release installer and device secure-storage verification remain open. No production Flutter application or production client dependency set has been approved.

**Exit evidence (2026-12-21):** Employee API CI run [#167](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761519616) passed, including Employee integration and PostgreSQL 19 migration tests. Bilingual Flutter POC CI run [#74](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50643970624) passed both Android and Windows tests, debug builds and artifact uploads. This is an automated POC milestone only; it is not a production release. Physical QR scanner testing was deliberately skipped. Live factory API, target phone/printer, release signing, offline recovery, Hindi PDF font and company-approved contract template remain open. Flutter POC source and automated Windows/Android build/widget-test checks are complete; remaining client proof includes physical USB scanner/camera testing, QR generation/validation, printing, encrypted offline storage/recovery, release packaging and install/upgrade tests. Production client screens and printable employee profile follow only after those POC results and package decisions. Legal contract output remains blocked until the company-approved template is supplied.

## Phase 2 — Masters, Purchases and Warehouse foundation (in progress)\n\n**Master Data increment (2026-12-21):** Units of measure, item master, item-specific UOM conversions and storage locations are implemented on `feature/master-data-warehouse-foundation`. V2 migration and backend integration tests passed on disposable PostgreSQL 19 in CI run [#170](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761752858). Flutter analysis, widget/API tests, Windows debug build and artifact uploads passed in run [#75](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761752944); Android APK verification is tracked in the same run. No production client adoption, live API connection or local migration is claimed. Next dependency: Supplier Master and Purchases (PO and Goods Receipt), followed by the Warehouse stock movement ledger.\n

- Customers, suppliers, items, UOM conversions, specifications, machines and locations.
- Purchase Orders, Goods Receipts, receipt inspection state and supplier reconciliation.
- Warehouse movement ledger, reel balances, locations, reservation and stocktake.
- Opening stocktake and reconciliation process.

**Exit:** stock arithmetic, receiving, issue, transfer, reservation and adjustment tests pass.

## Phase 3 — Sales and Production

- Sales Orders and controlled order/specification revisions.
- Job Cards linked to Sales Orders.
- Daily production stage events, corrugated WIP, output, waste and rework.
- Operator-to-stage responsibility and Quality-only inspection outcomes.

**Exit:** one real order can be followed through material issue and production with full quantity reconciliation.

## Phase 4 — Quality digitisation

- Build distinct digital forms from the source workbooks.
- Preserve source labels, five observations where present, test methods, print layout and report retrieval by date/Job Card.
- Add outlier/special-attention workflow, secondary inspection and Admin review.
- Verify live standards, units and instrument calibration masters with the Quality Inspector.

**Exit:** the Quality Inspector validates each form against the physical factory format and representative records.

## Phase 5 — Maintenance

- Breakdown report/record, technician assignment, repair log, parts used and post-repair test.
- Machine operational availability for Production.

**Exit:** breakdown stays open until the machine is confirmed operational; spare inventory deduction is correct.

## Phase 6 — Finished stock, Dispatch and delivery

- Finished-box receipt, batch/location, allocation and reservation.
- Dispatch request from Sales, pre-populated handoff, shipment, inspection, loading and challan.
- Transporter update, Sales customer confirmation, quantity discrepancy and return flows.

**Exit:** complete Sales-to-warehouse-to-dispatch-to-customer traceability passes, including partial shipments and critical inspection failures.

## Phase 7 — Offline, remote access, hardening and pilot

- Controlled low-risk local outbox, conflict queue and idempotent sync.
- Gurgaon encrypted replica/copy, monitoring and recovery testing.
- Full backup/restore test, security review, Windows and Android packaging.
- Pilot with real factory users, validate opening stock and open orders, record defects, train users and obtain Admin sign-off.

**Exit:** all release gate tests pass; unresolved issues are documented and explicitly dispositioned.

## Implementation rule

Every phase must produce an integrated, testable capability and update this roadmap with actual evidence. Do not apply the V1 migration to the user's PostgreSQL 19 database until Flyway compatibility is verified and a disposable-database migration test passes. Do not claim a feature, test or deployment is complete without current evidence.
