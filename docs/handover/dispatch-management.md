# Dispatch Management — engineering handover

**Repository:** `mittalshaurya/-factory-management-erp`
**Current source branch:** `integration/full-erp-source-consolidation`
**Original module branch:** `feature/dispatch-management-java`
**Base:** `feature/employee-user-management-java`
**Design:** [docs/modules/dispatch-management-design.md](../modules/dispatch-management-design.md)
**Plan:** [2026-12-21-dispatch-management.md](../superpowers/plans/2026-12-21-dispatch-management.md)
**Canonical requirements:** [Factory Management Software — Requirements & Decisions](https://app.notion.com/p/4300e3530bda81fc8351df687153e3aa)

## Delivered so far

- `apps/api/src/main/java/com/factoryerp/dispatch/domain/DispatchPolicy.java`: pure Java, database-independent shipment policy.
- `apps/api/src/test/java/com/factoryerp/dispatch/domain/DispatchPolicyTest.java`: JUnit coverage for quantity authority, loading gates, Quality overrides, transport snapshots, quantity reconciliation, cancellation and delivery ownership.
- `.github/workflows/dispatch-api-ci.yml`: Java 25 / Maven CI and inherited API regression tests against an isolated PostgreSQL service.
- `apps/api/src/main/resources/db/migration/V900__dispatch_management.sql`: additive branch-local PostgreSQL tables for shipments, transporter updates and loading events, plus Dispatch permission codes. ADMIN receives the new permissions; no department role is granted. `V900` is a temporary high version to avoid parallel-branch collisions and must be renumbered before integration.
- `apps/api/README.md`: policy slice and explicit persistence blockers.
- `docs/modules/dispatch-management-design.md` and `docs/superpowers/plans/2026-12-21-dispatch-management.md`: workflow, boundaries, plan and acceptance criteria.

## Hard ownership boundaries

- **Sales:** dispatch request creation/assignment, order details, cancellation reference and final customer delivery confirmation.
- **Warehouse:** finished-stock availability, reservation, allocation, allocation quantity, stock release and every stock ledger movement.
- **Quality:** final box/vehicle inspections, severity and Quality report approvals.
- **Dispatch:** shipment coordination, actual loaded quantity, Delivery Challan reference, factory-exit completion and transporter updates/discrepancy findings.
- **Admin/shared security:** Admin/delegate approvals, global Admin override and attributable audit.

The domain policy accepts opaque external references only. It does not create parallel records or write to Sales, Warehouse, Quality or employee data.

## Current code behaviour

- Partial shipment and post-allocation quantity changes need prior Admin/delegate approval for the exact shipment and quantity.
- Shipment quantity cannot exceed the Sales order or Warehouse allocation.
- Loading requires the Warehouse allocation reference, transporter/vehicle/driver references and detail snapshots, one Delivery Challan reference, and both Quality inspection clearances.
- Critical inspection failures block loading; only Admin can explicitly override a critical failure. Minor failures require Admin/delegate override. No critical/minor thresholds are invented.
- Actual loaded quantity must reconcile exactly to the approved shipment quantity before Dispatch completion.
- Pre-loading cancellation requires Sales cancellation and Warehouse reservation-release references. In-progress cancellation requires shipment-scoped Admin/delegate approval.
- Dispatch completion is factory exit, not customer delivery confirmation. Dispatch cannot write Sales-owned customer confirmation.

**Security note:** `AuthorityApproval` is evidence passed to a policy after the future application service has authorised the actor using the shared security context. It is not itself an authentication or permission check. Do not accept client-supplied authority enum values as proof of Admin/delegate rights.

## Verification checkpoint

- The latest branch push triggered Dispatch API CI run [51157312808](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51157312808), run #11. It was queued at the last poll; no test result is available yet.
- Initial Dispatch API CI run [50763683577](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50763683577) was in progress at the last poll. Its Maven step had started; no pass/fail conclusion has yet been verified.
- The workflow was subsequently updated only by the API README documentation commit. Recheck the branch's newest workflow run and ensure it covers the latest branch head before marking this slice green.
- No local build or test run is claimed.
- The schema migration is committed but has not been applied. No local/factory database was changed; Flyway remains disabled by default.
- Initial JPA shipment entity/repository, transactional create/list/detail service and secured create/list/detail endpoints are committed. Shipment creation records an audit event. Partial shipment creation is Admin-only and requires a reason; the approval evidence is scoped to the generated Dispatch reference.\n- Transporter update history is now implemented with a JPA entity/repository, transactional service, secured list/record endpoints and shipment status/audit updates. It accepts status, transporter delivery report, discrepancy, failed-delivery and return events only after factory exit and an assigned transporter reference. Sales customer-delivery confirmation is not exposed by this API.\n- Domain policy tests now cover transporter update required fields and non-negative discrepancy quantities. PostgreSQL integration tests cover persistence/listing/audit-backed update flow and the pre-factory-exit block.
- Remaining lifecycle operations (Warehouse allocation snapshot, transport assignment, authoritative Quality clearance snapshots, challan readiness, loading, factory exit and cancellation), complete audit coverage for every transition, full cross-module integration and Flutter Dispatch screens remain outstanding. Transporter update history is now implemented as a separate post-factory-exit slice.

## Next steps

1. Recheck CI for latest branch head and resolve any compilation/test failures.
2. Add small policy tests for any uncovered authority/status edge cases, then rerun CI.
3. Implement Dispatch JPA entities/repositories and transactional services over the additive schema.
4. Implement secured read/write/approval/completion REST operations with server-side permission enforcement and audit events. Do not grant Dispatch roles by assumption.
5. Add PostgreSQL integration tests against disposable CI only; no local/factory migration.
6. Add Windows/Android client screens after the API contract is stable.
7. Integrate only after Sales publishes dispatch-request assignment, Warehouse publishes allocation/release contracts, and Quality publishes authoritative inspection-read contracts.

## 2026-12-23 — Delivery Challan capture slice

- Added `PUT /api/dispatch/shipments/{id}/delivery-challan` with `dispatch:write` authorization.
- The reference is recorded only while the shipment remains `ASSIGNED`; a different reference cannot replace an existing one.
- The operation records an audit event and does not advance readiness/loading state or claim Warehouse/Quality clearance.
- Added a PostgreSQL integration test for capture, replacement rejection and post-start rejection. CI verification is pending for the latest commit.

## Restrictions

Do not edit other module branches, do not mutate the user's database, do not invent vehicle/driver/transporter master fields or severity criteria, and do not merge cross-module code before the separate integration stage.


## 2026-12-23 — Transport assignment slice

- Added `PUT /api/dispatch/shipments/{id}/transport` with `dispatch:write` authorization.
- The service validates transporter, vehicle and driver references and their snapshots through the database-independent Dispatch policy.
- Assignment is restricted to the initial `ASSIGNED` state, persists snapshots on the shipment, returns those snapshots in shipment detail views and records an audit event.
- No transporter/vehicle/driver master schema was introduced and no other module's records are mutated.
- Verification is pending CI for the new commits; no local Maven test run is claimed.

## 2026-12-23 — Transporter update history slice

- Added `DispatchTransporterUpdate` and its repository over the existing `dispatch_transporter_updates` migration table.
- Added `DispatchTransporterUpdateService` and `DispatchTransporterUpdateController`.
- Added secured routes:
  - `GET /api/dispatch/shipments/{shipmentId}/transporter-updates`
  - `POST /api/dispatch/shipments/{shipmentId}/transporter-updates`
- Enforced post-factory-exit recording and an assigned transporter reference. Persisted event history, aggregate transporter delivery status and audit evidence in one transaction.
- Added domain validation tests and disposable PostgreSQL integration tests.
- Commits for this slice are on `feature/dispatch-management-java`; CircleCI verification is pending. No migration was applied to a local or factory database.


## 2026-12-23 — Cancellation capture slice

- Added `PUT /api/dispatch/shipments/{id}/cancel` with `dispatch:write` authorization.
- Pre-loading cancellation requires both the Sales cancellation reference and Warehouse reservation-release reference; Dispatch records evidence but does not mutate Sales or Warehouse records.
- In-progress cancellation while `LOADING` requires authenticated Admin role and a reason; approval is shipment-scoped and audited. Delegate approval is intentionally deferred until the shared delegate permission contract exists.
- Completed and already-cancelled shipments are rejected. Added disposable PostgreSQL integration coverage for pre-loading evidence and in-progress Admin approval.
- No migration was applied and no live database was changed. CI verification is pending.


## Sales customer delivery confirmation and order closure — 2026-12-25

**Original working branch:** `feature/sales-delivery-confirmation` (based on `integration/full-erp`).  
**Current implementation checkpoint:** V22 migration and Sales/Dispatch delivery-confirmation API source are added; this branch is not merged into the integration branch.

- Dispatch remains authoritative for factory exit, actual loaded quantity and transporter delivery updates. Sales reads a read-only Dispatch snapshot through `DispatchDeliveryLookup`; Sales does not query or update Dispatch tables directly.
- Sales records customer-side delivery outcome, delivered quantity, customer confirmer, confirmation time, optional evidence reference and customer findings. Confirmation is rejected until Dispatch has recorded factory exit and a positive actual loaded quantity.
- Customer confirmation is separate from transporter status. A transporter `DELIVERY_REPORTED` update does not close a Sales Order.
- Sales confirmation and Admin discrepancy dispositions are append-only revision records. Dispatch transporter-side findings remain in Dispatch; Sales customer-side findings remain in Sales. Admin resolution records a disposition, quantity accounted for, reason and optional reviewed-evidence reference.
- Sales Order closure requires every active Dispatch Request to have a Dispatch-created shipment and a current customer confirmation; no failed, refused or return-reported outcome may be outstanding; every partial/delivery discrepancy must have an Admin resolution; and delivered plus explicitly dispositioned quantity must equal the full Sales Order quantity. Closing appends a Sales Order version and audit event.
- Existing Sales order permissions remain Admin-only. No role/delegate permissions were broadened.
- `FAILED` and `REFUSED` outcomes require an Admin disposition before a follow-up Sales Dispatch Request can be created. The order remains open until the replacement shipment is customer-confirmed or an explicit quantity disposition accounts for the outstanding amount. `RETURN_REPORTED` and any unresolved customer-return record block closure and follow-up dispatch until Warehouse receipt, independent Quality inspection and Admin disposition are complete.
- Added V22, `DispatchDeliveryLookup`, its Dispatch-owned adapter, Sales service/controller endpoints and integration-test source. The test covers pre-factory-exit rejection, transporter update not closing the order, two-shipment confirmation, partial-delivery Admin disposition and final order closure.
- Tests/builds were not run because CI usage remains deferred. No Flyway migration was applied to a local or factory database, and no deployment occurred.
- The Flutter Sales Orders POC now exposes customer delivery outcome/evidence capture and Admin discrepancy disposition in the Dispatch Requests dialog; English/Hindi labels and API/widget test source have been added. These client tests have not been run.

**Remaining integration gates:** partial-dispatch and post-allocation quantity approval currently support Admin only; delegated approval remains blocked until named personnel and scopes are approved. Post-allocation quantity change is now implemented in the 2026-12-26 section below. Run backend PostgreSQL/Flyway integration tests and Flutter analyze/widget/build suites when CI capacity is available; no migration or deployment is authorized by this checkpoint.


## Customer return receipt and Quality disposition — V23, 2026-12-25

**Source branch:** `integration/full-erp-source-consolidation` (consolidates `feature/sales-delivery-confirmation`; original draft PR #18 remains open and unmerged).

- Sales reports a customer return against a specific Sales Dispatch Request and its confirmed Dispatch shipment. The report records requested whole-box quantity, customer findings and optional evidence. Reporting a return after order closure reopens the Sales Order to DRAFT with a new immutable order version; an unresolved return blocks further Dispatch Requests and order closure.
- Warehouse receives original QR box codes only when each code has an immutable Warehouse ISSUE movement for the linked Dispatch shipment. A physical box can be linked to only one customer return. Receipts are recorded per box and remain PENDING_QUALITY until an independent Quality decision.
- Quality inspects returned receipts through its own append-only inspection record. APPROVED, HELD and REJECTED are separate outcomes. Warehouse posts an immutable `RETURN_IN` stock movement only for APPROVED; HELD/REJECTED add no available stock.
- Sales Admin resolves a fully received and Quality-inspected return as CREDIT or REDELIVER. CREDIT accounts the returned quantity commercially. REDELIVER requires every returned box to pass Quality and creates a follow-up Sales Dispatch Request for the returned quantity; the request ID is recorded in a second immutable resolution revision. Both outcomes are audited and append-only.
- The original dispatched finished-box QR and original ISSUE movement are never reactivated or rewritten. Quality-approved `RETURN_IN` increases the Warehouse item/location stock ledger and creates a new available finished-box QR linked to the return receipt; the original QR remains DISPATCHED and is never reactivated. Warehouse creates a fresh, uniquely identified returned-box QR and a return batch only after Quality approval; the original dispatched QR and ISSUE movement remain immutable. The new QR is eligible for ordinary Warehouse allocation and Dispatch.
- Added V23 migration, Sales-owned return lookup, Warehouse receipt/return-stock port and adapter, Quality return-inspection service/API, Sales report/resolution APIs, and English/Hindi POC tabs/dialogs for Sales, Warehouse and Quality. API/integration test source was added.
- Existing role grants were reused; no permissions or role matrix were broadened.
- Tests/builds have not been run because CI usage remains deferred. V23 has not been applied to a local or factory database. No deployment or merge occurred.

**Remaining integration/verification gates:** partial-dispatch approval currently accepts Admin only; the approved delegate list/role assignment remains undefined. Post-Warehouse-allocation quantity-change request/approval is not implemented. Run Flyway/PostgreSQL integration tests and Flutter analyze/widget tests when CI capacity is available; then validate that a Quality-approved return receives exactly one fresh QR and is eligible for the normal Warehouse allocation path.

## 2026-12-26 — Sales Order cancellation shipment holds

- Added a Dispatch-owned cancellation adapter. It locks each linked shipment and stores the Sales cancellation reference without changing the shipment's existing status, loaded quantity, scan events or factory-exit evidence.
- All Dispatch writes now reject a shipment carrying a cancellation hold. Shipment reads expose the hold reference; Warehouse allocation lists exclude held shipments.
- Any factory-exited shipment blocks Sales Order cancellation and must be resolved through customer delivery/return workflow first. In-progress loading shipments remain on hold with their scans and active Warehouse reservations intact; no automatic reservation release occurs.
- Warehouse allocation now acquires the Dispatch row lock before Warehouse box/reservation locks, matching cancellation lock order and avoiding a Dispatch↔Warehouse lock inversion.
- Source and integration-test updates are unverified; no tests, builds, migration application or deployment occurred.

## 2026-12-26 — Resolve held Dispatch shipments after Production Manager decision (V26)

- After Production Manager disposition, held Dispatch shipments are marked CANCELLED and their temporary cancellation hold is cleared.
- Existing loading and scan history remains unchanged. Factory-exited shipments still block the original Sales cancellation command.

## 2026-12-26 — Transport assignment visibility

- Dispatch continues to capture transporter, vehicle and driver details on shipment assignment.
- The consolidated CEO dashboard now lists distinct recently used transporter, vehicle and driver references with their displayed names and last-use timestamps, so new assignments are visible to Admin/CEO.
- These remain shipment-linked snapshots, not a separate reusable Transport Master registry. A canonical master directory would require an additional approved schema and ownership decision.

## 2026-12-26 — Admin-approved post-allocation quantity changes

- Added `PUT /api/dispatch/shipments/{id}/allocated-quantity`, protected by the existing `dispatch:approve` permission and restricted to Admin accounts. Delegated approvers remain disabled until exact personnel and scopes are approved.
- The change is allowed only while the shipment is ASSIGNED, after an active Warehouse allocation exists, and before final box PDI, Delivery Challan, READY_TO_LOAD, loading or factory exit. The revised quantity must be a positive whole-box count no greater than the Sales Order.
- Dispatch records the Admin approver, reason, exact approved quantity and shipment scope in the existing quantity-approval snapshot and audit trail. The Sales-owned Dispatch Request planned quantity is updated and audited in the same transaction, so Sales and Dispatch retain matching planned shipment quantities.
- Warehouse releases the entire previous reservation set and creates a new allocation for the revised quantity from the same batch/item/location. If the new quantity cannot be allocated in full, the transaction rolls back and the previous allocation remains active.
- Old allocation reservation rows remain RELEASED; no stock movement is rewritten. The shipment remains ASSIGNED and must pass readiness again before loading.
