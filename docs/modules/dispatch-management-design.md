# Dispatch Management — Module Design and Handover

**Status:** Domain policy, branch-local PostgreSQL schema, initial shipment API and transporter-update history API implemented. Loading/readiness lifecycle, remaining approvals, full integration coverage and client delivery remain in progress. User approved Dispatch-owned schema and API permissions on this branch; Flyway remains disabled and no database was migrated.
**Branch:** `feature/dispatch-management-java`
**Base:** `feature/employee-user-management-java`
**Requirements source:** Notion — Factory Management Software — Requirements & Decisions.
**Module boundary:** Dispatch owns the physical shipment workflow and transporter-side updates. Sales owns dispatch-request creation/assignment and customer delivery confirmation. Warehouse owns all stock balances, reservations, allocations and stock movements. Quality owns final box/vehicle inspection outcomes.

## 1. Purpose

Handle each physical shipment from Sales assignment through final checks, loading, factory exit and transporter-reported delivery updates. Keep dispatch completion distinct from customer delivery confirmation.

## 2. Approved workflow

1. Sales creates the dispatch request and assigns it to Dispatch. The assigned record arrives with the existing order details and required quantity populated; Dispatch does not recreate a Sales order.
2. Warehouse allocates finished stock and provides an authoritative allocation reference and quantity. Dispatch consumes this information read-only.
3. Dispatch coordinates the shipment, vehicle, transporter and driver assignment. The shipment records a snapshot of the actual details used.
4. Before loading, the Quality Inspector records and approves the final box and vehicle/transport inspection. Dispatch does not issue a quality decision.
5. The Delivery Challan is linked one-to-one with the actual physical shipment and its order, Warehouse allocation, vehicle and Dispatch record.
6. Loading is recorded with the actual physical quantity. Dispatch reconciles it against the Warehouse allocation and any approved shipment quantity.
7. Dispatch completion records the factory-exit/shipment-completion event. It does not mean customer delivery is confirmed.
8. Dispatch records transporter-provided delivery updates and transporter-side discrepancy findings. Sales records its own customer-side findings and confirms final delivery. Admin handles unresolved disputes.

## 3. Rules to preserve

- Each physical shipment/vehicle dispatch is a separate Dispatch record. One truck may carry several orders, but every order's quantities, documents and Quality checks remain separately traceable; the same vehicle reference may therefore appear on multiple Dispatch records.
- A partial dispatch is allowed only with prior Admin or explicitly authorised-delegate approval. The approval is scoped to a specific shipment and quantity, with a reason. A later partial shipment needs a fresh approval.
- After Warehouse allocation, a Dispatch-requested quantity change requires Admin/delegate approval. Warehouse remains the authority for the allocation and stock ledger; Dispatch never edits stock.
- A quantity larger than the authoritative Warehouse allocation cannot be loaded.
- Critical inspection failures block loading. Minor failures may be overridden only by Admin or an explicitly authorised delegate. The system-wide Admin override remains available; a critical-failure override must be an explicit Admin action with a reason and audit evidence. No numeric severity criteria are invented here.
- Sales cancellation before loading requires a Sales cancellation reference and Warehouse reservation-release transaction. Admin/delegate approval is required only when a shipment or exception is already in progress.
- Dispatch records transporter delivery updates; Sales alone records customer delivery confirmation. Transporter-reported delivery is not a customer confirmation and must not close the Sales Order.
- Delivered-quantity discrepancies keep the departments' findings separate: Dispatch records transporter-side findings; Sales records customer-side findings; Admin resolves unresolved disputes.
- Failed/refused deliveries and customer returns remain traceable. Returned boxes are not saleable stock until Warehouse and Quality check them.

## 4. Ownership boundaries and integration contracts

| Concern | Owner | Dispatch behaviour |
|---|---|---|
| Sales order and dispatch request | Sales | Receives assigned order/request reference and snapshots required details; does not create or amend Sales orders. |
| Stock reservation/allocation/balance | Warehouse | Reads allocation reference/quantity. Does not reserve, release, adjust or deduct stock. |
| Quality inspection report/outcome | Quality | Reads the approved box and vehicle inspection result/report references. Does not create or approve Quality reports. |
| Customer delivery confirmation and Sales Order closure | Sales | Reads confirmed delivery status; does not mark customer delivery confirmed. |
| Global override and audit | Admin/shared security | Requires attributable authority, reason and retained audit evidence. |
| Transporter/vehicle/driver master data | Dispatch/master-data contract to be finalised | Shipment carries opaque master references and a snapshot of the actual details used. No speculative master-data fields are introduced in this slice. |

## 5. First implementation slice

This branch starts with pure Java domain policy, independent of JPA, database engine and other unfinished module APIs:

- Quantity rules for full versus partial dispatch and post-allocation quantity changes.
- Loading readiness gates for a Warehouse allocation, shipment-scoped approval, transport assignment/snapshots, one Delivery Challan reference, and both Quality inspection clearances.
- Severity-aware inspection override rules without invented criteria.
- Loaded-versus-approved quantity reconciliation before Dispatch completion.
- Cancellation rules before loading versus in-progress exceptions.
- A separate delivery progress/status contract that prevents Dispatch from recording Sales-owned customer confirmation.

The slice uses opaque references to Sales orders, Warehouse allocations, Quality reports and master records. It does not create foreign keys or parallel master tables.

## 6. Explicitly deferred until approval or integration

- PostgreSQL is the approved backend database direction in the current project architecture. The additive Dispatch-owned schema is in `V900__dispatch_management.sql`; `V900` is a branch-local collision-avoidance placeholder and must be renumbered during integration.
- The migration defines shipment, transporter-update and loading-event records; external Sales/Warehouse/Quality references remain opaque strings, not cross-module foreign keys.
- Dispatch permission codes are `dispatch:read`, `dispatch:write`, `dispatch:approve` and `dispatch:complete`. The migration grants them to ADMIN only. No Dispatch employee or department role is granted access until the shared role matrix is approved.
- API endpoints must use Spring method security and authenticated principals. Client-supplied authority values are never accepted as proof of Admin/delegate approval; approval authority must be derived from authenticated server-side security.
- Transporter, vehicle and driver master field lists and numbering rules are not invented.
- Delivery Challan numbering/template, statutory GST/e-way-bill behaviour and printer integration remain unimplemented.
- Exact critical/minor inspection criteria are owned by Quality/factory rules and are not guessed.
- Flutter Windows/Android Dispatch screens and offline sync are deferred until stable API and permission contracts exist.
- Cross-module API calls and foreign keys are deferred until Sales, Warehouse and Quality publish their integration contracts.

## 7. Verification and handover

- The domain policy remains database-independent and has JUnit coverage.
- The additive schema is committed but has not been applied to any database. Flyway remains opt-in and disabled by default.
- Branch-local migration version `V900` is provisional and must be reconciled with other module branches before integration.
- The next coding checkpoint is JPA persistence, transactional application services, secured REST endpoints, audit events and PostgreSQL integration tests against a disposable database. No local/factory database migration or production deployment is permitted by this work.


## 8. Transport assignment vertical slice

- `PUT /api/dispatch/shipments/{id}/transport` assigns the transporter, vehicle and driver to an existing shipment.
- The request requires opaque master references plus non-empty detail snapshots for all three assigned records. Dispatch does not create or modify master records.
- Assignment is accepted only while the shipment is `ASSIGNED`; reassignment after the shipment advances is rejected.
- Shipment detail responses include the saved transport snapshots so the details used for that shipment remain visible even if a master record changes later.
- The operation uses `dispatch:write` and records an attributable audit event containing the changed references.
- The migration's existing snapshot JSONB columns are reused; no schema change or cross-module foreign key is introduced.

## 10. Delivery Challan capture vertical slice

- `PUT /api/dispatch/shipments/{id}/delivery-challan` records the Dispatch-owned Delivery Challan reference on a shipment.
- The reference is required and limited to 120 characters.
- Capture is restricted to the initial `ASSIGNED` state. A different reference cannot replace an already recorded challan, and the reference cannot be changed after the shipment advances.
- The endpoint uses `dispatch:write` and records an attributable audit event.
- Recording a challan does not mark the shipment ready, start loading, or assert that Warehouse allocation or Quality clearance has been verified.
- No new migration or cross-module dependency is introduced; the existing shipment column is used.

## 9. Transporter update history vertical slice

The Dispatch API now provides a first persisted transporter-update history slice:

- `GET /api/dispatch/shipments/{shipmentId}/transporter-updates` lists updates newest first.
- `POST /api/dispatch/shipments/{shipmentId}/transporter-updates` records a transporter-reported event.
- Supported event types: `STATUS_UPDATE`, `DELIVERY_REPORTED`, `DISCREPANCY_REPORTED`, `DELIVERY_FAILED` and `RETURN_REPORTED`.
- Updates are accepted only after the shipment is `DISPATCH_COMPLETED` and a transporter reference is assigned.
- A normal status update requires a reported status. A discrepancy requires a non-negative quantity and explanatory note. Failed delivery and return events require an explanatory note.
- Each event stores the assigned transporter reference, optional location/time/evidence, authenticated recording account and server recording timestamp.
- Shipment-level transporter status is updated in the same transaction and an audit event is written.
- This endpoint does not accept or write Sales customer-delivery confirmation.
- Both endpoints use existing `dispatch:read` / `dispatch:write` permissions. Until the shared role matrix is approved, the branch migration grants these only to ADMIN.
- The PostgreSQL table was already present in the branch-local Dispatch migration; no new migration or live database change was made.

Verification for this slice is pending the next CircleCI run. A PostgreSQL integration test covers recording/listing a transporter discrepancy after factory exit and rejection of updates before factory exit.


## 11. Cancellation capture vertical slice

- `PUT /api/dispatch/shipments/{id}/cancel` records a Dispatch cancellation and audit event.
- Before loading (`ASSIGNED` or `READY_TO_LOAD`), the request requires both the Sales cancellation reference and Warehouse reservation-release reference. Dispatch stores references only; it does not execute either module's cancellation or stock-release operation.
- During `LOADING`, cancellation requires an authenticated Admin role and a reason. Approval evidence is scoped to the Dispatch reference and retained on the shipment.
- Completed and already-cancelled shipments cannot be cancelled.
- The shared authorised-delegate identity/permission contract is not yet available, so this slice deliberately supports Admin only for in-progress cancellation; delegate support remains deferred rather than inferred.
- The operation is protected by `dispatch:write` and writes an attributable audit event. No new schema or cross-module foreign key is introduced.
