# Dispatch Management implementation plan

**Branch:** `feature/dispatch-management-java`
**Baseline:** latest Employee API feature branch; this branch is independent and must not be merged into another active module branch while parallel work is in progress.

## Scope

Deliver the Dispatch-owned shipment policy layer only. Preserve Sales, Warehouse and Quality ownership. Do not introduce a database engine decision, schema, JPA entity, migration, permission grant, foreign key or cross-module API dependency.

## Implementation steps

1. Record the approved dispatch lifecycle and ownership boundaries in `docs/modules/dispatch-management-design.md`.
2. Implement a database-independent Java policy model for:
   - shipment quantity and scoped partial/quantity-change approval;
   - loading readiness (Warehouse allocation, transport snapshots, Delivery Challan and both Quality gates);
   - critical/minor inspection failure and override limits;
   - loaded quantity reconciliation before factory-exit completion;
   - cancellation before loading and Admin/delegate approval for in-progress exceptions;
   - transporter updates versus Sales-owned customer delivery confirmation.
3. Add JUnit tests for positive flows and all blocking/authority boundaries.
4. Add a Dispatch-specific API CI workflow using an ephemeral PostgreSQL service only for the inherited API regression tests; keep local/production Flyway disabled.
5. Update API/module documentation and handover with exact tests and CI evidence.

## Acceptance criteria for this slice

- Partial dispatch cannot proceed without a shipment-scoped approval for the exact quantity and reason.
- A dispatch cannot load more than Warehouse allocated.
- A post-allocation quantity change cannot proceed without matching Admin/delegate approval; Dispatch never changes the allocation.
- Loading cannot start without the authoritative allocation reference, transport/master snapshots, one shipment Delivery Challan reference and both cleared Quality gates.
- Unresolved critical failures block loading; minor failures require Admin/delegate override; critical override requires Admin.
- A mismatch between planned/approved and actual loaded quantity blocks Dispatch completion.
- Pre-loading cancellation records Sales cancellation and Warehouse release references; in-progress cancellation requires Admin/delegate approval.
- Dispatch completion and customer delivery confirmation remain separate. Dispatch cannot write Sales-owned customer confirmation.
- Transporter/vehicle references may be reused across distinct shipment records so one truck may carry multiple separately traceable orders.
- Automated unit tests pass. Existing Employee API regression tests pass in CI.
- No production database or schema is changed.

## Blockers for the next vertical slice

Before adding persistence/API/client screens, obtain the user's explicit approval of the database engine/schema approach and resolve the delegate permission assignment. Integration also waits on stable Sales dispatch-assignment, Warehouse allocation and Quality-inspection read contracts.
