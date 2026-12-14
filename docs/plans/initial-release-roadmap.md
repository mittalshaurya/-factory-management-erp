# Initial-release implementation roadmap

The ERP is a multi-module system. Build and validate in dependency order, not as parallel disconnected screens.

## Phase 0 — Repository and technical proof of concept

- Create private GitHub repository and protect main branch.
- Verify PostgreSQL, FastAPI and Flutter (Windows/Android) against the proof checklist.
- Prove local server networking, VPN/remote access, off-site replica, backup restore and QR/printing.
- Record versions, commands, test results and any technology decision changes.

**Exit:** reproducible development setup, passing proof checks and a written technical decision log.

## Phase 1 — Core platform

- User, employee, department, role and delegated-action masters.
- Authentication, MFA for privileged accounts, session revocation and backend permissions.
- Audit event model and immutable record revision history.
- File/attachment service with permission checks.
- Application language framework (English/Hindi).

**Exit:** role and audit acceptance checks pass before operational data is introduced.

## Phase 2 — Masters, Purchases and Warehouse foundation

- Customers, suppliers, items, UOM conversions, specifications, machines and locations.
- Purchase Orders, Goods Receipts, receipt inspection state and supplier reconciliation.
- Warehouse movement ledger, reel balances, locations, reservation and stocktake.
- Opening stocktake and reconcilation process.

**Exit:** stock arithmetic, receiving, issue, transfer, reservation and adjustment tests pass.

## Phase 3 — Sales and Production

- Sales Orders and controlled order/specification revisions.
- Job Cards linked to Sales Orders.
- Daily production stage events, corrugated WIP, output, waste and rework.
- Operator-to-stage responsibility and Quality-only inspection outcomes.

**Exit:** one real order can be followed through material issue and production with full quantity reconcilation.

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
- Full backup/restore test, security review, Windows and Android packaging
- Pilot with real factory users, validate opening stock and open orders, record defects, train users and obtain Admin sign-off.

**Exit:** all release gate tests pass; unresolved issues are documented and explicitly dispositioned.

## Implementation rule

Do not build all department screens at once. Every phase must produce an integrated, testable capability and update this roadmap with actual evidence.

