# Dispatch Management — engineering handover

**Repository:** `mittalshaurya/-factory-management-erp`
**Branch:** `feature/dispatch-management-java`
**Base:** `feature/employee-user-management-java`
**Design:** [docs/modules/dispatch-management-design.md](../modules/dispatch-management-design.md)
**Plan:** [2026-12-21-dispatch-management.md](../superpowers/plans/2026-12-21-dispatch-management.md)
**Canonical requirements:** [Factory Management Software — Requirements & Decisions](https://app.notion.com/p/4300e3530bda81fc8351df687153e3aa)

## Delivered in the first vertical slice

- `apps/api/src/main/java/com/factoryerp/dispatch/domain/DispatchPolicy.java`: pure Java, database-independent shipment policy.
- `apps/api/src/test/java/com/factoryerp/dispatch/domain/DispatchPolicyTest.java`: JUnit coverage for quantity authority, loading gates, Quality overrides, transport snapshots, quantity reconciliation, cancellation and delivery ownership.
- `.github/workflows/dispatch-api-ci.yml`: Java 25 / Maven CI and inherited API regression tests against an isolated PostgreSQL service.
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

- Initial Dispatch API CI run [50763683577](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50763683577) was in progress at the last poll. Its Maven step had started; no pass/fail conclusion has yet been verified.
- The workflow was subsequently updated only by the API README documentation commit. Recheck the branch's newest workflow run and ensure it covers the latest branch head before marking this slice green.
- No local build or test run is claimed.
- No database schema, migration, JPA entity, endpoint, permission seed, client screen or live integration has been created.
- No local/factory database was changed. Flyway remains disabled by default.

## Next steps

1. Recheck CI for latest branch head and resolve any compilation/test failures.
2. Add small policy tests for any uncovered authority/status edge cases, then rerun CI.
3. Stop before persistence. The production database engine is unconfirmed, and the user must explicitly approve a new Dispatch schema before any migration/entity work.
4. After database/schema approval, implement a minimal additive Dispatch-owned persistence model and API, with server-side permission enforcement. Do not grant Dispatch roles by assumption.
5. Integrate only after Sales publishes dispatch-request assignment, Warehouse publishes allocation/release contracts, and Quality publishes authoritative inspection-read contracts.
6. Add Windows/Android client screens only after stable API and permission contracts exist.

## Restrictions

Do not edit other module branches, do not mutate the user's database, do not invent vehicle/driver/transporter master fields or severity criteria, and do not merge cross-module code before the separate integration stage.
