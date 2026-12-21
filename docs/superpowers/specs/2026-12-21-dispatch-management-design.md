# Dispatch Management — Design

**Date:** 2026-12-21  
**Branch:** `feature/dispatch-management-java`  
**Status:** Design proposal based on the approved Dispatch workflow and adopted decision pack. The workflow ownership rules below are approved; the proposed API/data model and endpoint names are engineering proposals. No database schema or production deployment is approved by this document.

## 1. Goal

Implement the Dispatch team's work after Sales assigns a shipment request and Warehouse allocates finished-box stock. Dispatch prepares and executes each physical shipment, records actual loading, generates one Delivery Challan per shipment, tracks transporter-reported progress and records delivery exceptions.

Dispatch must not create or modify Sales Orders, own finished-stock balances/reservations, perform Quality inspections or confirm customer delivery.

## 2. Approved ownership and integration boundaries

| Responsibility | Owner | Dispatch behaviour |
| --- | --- | --- |
| Customer order and dispatch request | Sales | Receive the assigned request with its existing order details and required quantity. Do not recreate or edit the Sales order. |
| Finished-box storage, reservation and stock allocation | Warehouse | Consume an allocation reference and quantity snapshot. Never post stock, release a reservation or change the authoritative allocation. |
| Final box/vehicle inspection and inspection decision | Quality Inspector | Require a Quality-owned final inspection result before loading. Store/reference its ID; do not build a duplicate inspection form or approve it from Dispatch. |
| Shipment preparation, physical loading and factory exit | Dispatch | Record vehicle, driver, transporter, challan, actual loaded quantity and departure/exit event. |
| Customer delivery confirmation and order closure | Sales | Show the separate delivery-confirmation state supplied by Sales. Dispatch transporter updates do not confirm customer delivery or close the Sales order. |
| Exceptional approvals and dispute resolution | Admin / explicitly authorised delegate | Enforce the specific approval gates below and retain actor, reason, time and audit evidence. |
| Returned-stock disposition and stock adjustment | Warehouse / Quality | Record the linked exception only. Returned boxes are not saleable stock until Warehouse/Quality disposition. |

Until the other feature branches are integrated, Dispatch will use opaque external identifiers and immutable handoff snapshots for Sales assignments, Warehouse allocations and Quality reports. Do not create shadow Sales, Warehouse or Quality tables.

## 3. Approved workflow and controls

1. **Assignment:** Sales creates and assigns a dispatch request. Dispatch receives the order/customer details and required quantity pre-populated.
2. **Allocation:** Warehouse owns the allocation. Dispatch records the external allocation reference and the allocated quantity; allocation is not recreated or adjusted in this module.
3. **Shipment quantity:** The planned shipment quantity must match the Warehouse allocation unless Admin or an explicitly authorised delegate approves a change. A partial shipment caused by insufficient finished stock needs prior approval for that specific shipment and quantity, with a reason. A later partial shipment requires a fresh approval. The unshipped order balance stays linked to the original order; Dispatch must not automatically create another dispatch request.
4. **Pre-loading quality gate:** The Quality Inspector records and approves the final box/vehicle inspection using the Quality workflow. A critical failure blocks loading, except for the previously approved exceptional Admin override with a reason and audit record. A minor failure can be overridden only by Admin or an explicitly authorised delegate, with the failure and override recorded. Dispatch cannot substitute its own approval for the Inspector's decision.
5. **Vehicle and driver assignment:** Select an active transporter, vehicle and driver. Preserve snapshots of the actual details used on each shipment even if master data is later edited.
6. **Loading:** Record loading start/completion and the actual physical quantity loaded. Do not allow loading above the currently authorised quantity. Any short load or other difference is retained as a traceable exception; never silently alter the Warehouse allocation.
7. **Documents:** Generate exactly one Delivery Challan per actual shipment, linked to the Sales order/request, Warehouse allocation, Dispatch record and vehicle/driver/transporter snapshot.
8. **Transport run:** One truck may carry multiple orders only when each order's shipment, quantity, challan and Quality checks remain independently traceable. The proposed model uses a shared transport-run/trip record to group shipment records on the same vehicle; each order shipment retains its own challan. If an order uses multiple vehicles/physical shipments, create a separate Dispatch record per shipment.
9. **Factory exit:** Record actual departure/exit and mark the Dispatch workflow `DISPATCH_COMPLETED`. This is separate from customer delivery confirmation.
10. **Delivery updates:** Append transporter-reported updates against the shipment. Sales separately records customer delivery confirmation, confirmer and time/evidence when available. Sales Order closure remains owned by Sales.
11. **Exceptions:** Record delayed/failed/refused delivery, customer-side discrepancy references, transporter-side quantity findings and return events against the original shipment. Dispatch records transporter evidence; Sales records customer evidence; Admin resolves an unresolved discrepancy. Do not adjust stock or mark returns saleable in Dispatch.
12. **Cancellation:** A pre-loading cancellation is recorded from Sales' cancellation decision; Warehouse remains responsible for releasing the reservation through a linked stock transaction. Admin approval is required only where a shipment or exception is already in progress.

## 4. Proposed lifecycle

The following states are implementation proposals to make the approved workflow executable. State changes must be server-side, permission-checked and audited.

- `ASSIGNED`
- `AWAITING_WAREHOUSE_ALLOCATION`
- `AWAITING_QUANTITY_APPROVAL`
- `AWAITING_FINAL_QUALITY_CLEARANCE`
- `READY_TO_LOAD`
- `LOADING`
- `LOADED`
- `DISPATCH_COMPLETED`
- `CANCELLED_BEFORE_LOADING`
- `ON_HOLD`

Transporter delivery milestones are a separate append-only event timeline, not a reason to keep the Dispatch workflow open after factory exit. The Sales-owned customer-delivery state is displayed separately and is not writable by Dispatch.

## 5. Proposed domain model

The following is a proposed additive module model. Exact SQL names and migration version will be finalised after the user approves the Dispatch persistence schema.

- **DispatchRecord:** one Sales-assigned order shipment / physical shipment, with opaque Sales request and order references, immutable order/customer/specification snapshots, required and proposed shipment quantities, state, timestamps and optimistic version.
- **WarehouseAllocationReference:** external allocation ID, allocated quantity, reference version/time and snapshot. No local stock balance or stock movement.
- **DispatchQuantityApproval:** shipment-specific requested quantity, prior allocated quantity, reason, decision, approver account, decision time and audit linkage. A later shipment/change uses a new approval record.
- **Transporter:** master identity/name and operational contact fields needed for shipment execution.
- **Vehicle:** unique registration identifier, descriptive vehicle type and active state; capacity or other attributes remain optional until real requirements are supplied.
- **Driver:** minimal identity/contact record needed to identify the driver; do not collect Aadhaar or unrelated sensitive data.
- **TransportRun:** one vehicle/driver/transporter trip that can group multiple independently traceable Dispatch records. Snapshot the selected master details on the run and shipment.
- **ShipmentQualityReference:** opaque reference to the Quality-owned final box/vehicle inspection and the gate result consumed by Dispatch. Quality remains authoritative for observations, severity and approval; Dispatch never recalculates tolerances.
- **LoadingRecord:** loading start/end, actual quantity loaded, recording account, timestamps and version.
- **DeliveryChallan:** unique challan number and immutable shipment/order/allocation/transport snapshots; one challan per actual shipment.
- **TransportUpdate:** append-only transporter status, event time, received time, source/reference and note.
- **DispatchException:** type, affected shipment/quantity, reason, supporting evidence reference, resolution owner/status and audit history. Stock disposition remains external.
- **DispatchAudit:** use the existing central audit service for all mutations, approvals, overrides, cancellations and status transitions; avoid a duplicate audit subsystem.

## 6. Proposed API surface

The exact routes can be adjusted to existing repository conventions during implementation.

- `GET /api/dispatch/records` — permission-filtered dispatch queue/history.
- `GET /api/dispatch/records/{id}` — shipment detail and timeline.
- `POST /api/dispatch/assignments` — idempotently accept a Sales assignment handoff; reject duplicate source references.
- `POST /api/dispatch/records/{id}/allocation-reference` — record/refresh the Warehouse allocation snapshot.
- `POST /api/dispatch/records/{id}/quantity-change-requests` — request a planned shipment quantity change.
- `POST /api/dispatch/records/{id}/quantity-approvals` — approve/reject a shipment-specific partial or changed quantity.
- `POST /api/dispatch/records/{id}/quality-clearance-reference` — attach the Quality-owned final inspection reference/result.
- `POST /api/dispatch/records/{id}/transport-run` — assign an active vehicle, driver and transporter.
- `POST /api/dispatch/records/{id}/loading` — record actual loading and validate the authorised quantity.
- `POST /api/dispatch/records/{id}/challan` — generate and retrieve the immutable per-shipment challan.
- `POST /api/dispatch/records/{id}/departure` — record factory exit and mark Dispatch Completed.
- `POST /api/dispatch/records/{id}/transport-updates` — append a transporter milestone.
- `POST /api/dispatch/records/{id}/exceptions` — record a delivery/quantity/return exception.
- Admin-managed CRUD endpoints for transporter, vehicle and driver masters, using deactivate rather than hard delete.

All mutation endpoints are idempotent where they accept externally delivered events. They use the current authenticated account and central audit service. No database connection is exposed to clients.

## 7. Permissions and safety

Proposed action-specific permission codes:

- `dispatch:read`
- `dispatch:work`
- `dispatch:masters:manage`
- `dispatch:quantity:approve`
- `dispatch:quality:critical-override`

The named permissions are a design proposal, not a new role assignment. Until the user's detailed role/delegate matrix is approved, grant the new permissions to ADMIN only. Do not grant them to all EMPLOYEE accounts or infer access solely from a department label. A delegate can approve only an action explicitly assigned to that delegate; critical-quality override remains Admin-only. Every approval/override records actor, reason, timestamp and before/after values.

Use optimistic locking for concurrent updates, unique external source references, unique challan numbers and append-only events. No hard deletion of operational shipment history. Validate positive quantities and prevent loading above the authorised shipment quantity. The Warehouse allocation remains the authority for stock quantities.

## 8. Explicit exclusions

- Sales customer/order creation, order amendments, cancellation decision and customer-delivery confirmation.
- Warehouse finished-stock balances, stock reservations/releases, allocation, picking, inward, return disposition and stock ledger.
- Quality inspection forms, quality measurements, severity definitions, calibration logic or Inspector approval.
- Production job cards, goods receipt, purchasing, invoice/GST/e-way bill/tax logic, Tally/accounting, customer portals, SMS/WhatsApp.
- Automatic creation of another partial dispatch request or automatic resolution of quantity disputes.
- Production deployment, local database migration, real factory master-data seeding or production Flutter-client adoption.

## 9. Verification requirements

- Contract/integration tests reject duplicate Sales handoffs and preserve source references.
- A shipment cannot proceed without a valid Warehouse allocation reference and approved quantity.
- Partial shipment and post-allocation quantity change require a prior shipment-specific Admin/delegate approval with reason.
- Later partial shipments require independent fresh approval.
- Dispatch cannot self-approve a final Quality inspection.
- Critical quality failure blocks loading unless a reasoned Admin-only exceptional override is recorded.
- Minor quality failure blocks loading until an authorised Admin/delegate override is recorded.
- Loading above authorised quantity is rejected; actual short load is preserved as a discrepancy.
- Each actual shipment receives one unique challan with correct snapshots.
- One transport run can group multiple order shipments without mixing quantities, challans or Quality checks.
- Multiple vehicles/physical shipments for one order remain separate Dispatch records.
- Factory exit sets Dispatch Completed independently of Sales' Customer Delivery Confirmed state.
- Transporter updates cannot close the Sales order.
- Failed/refused delivery and returns remain linked; Dispatch cannot add returned quantity to saleable stock.
- Employee/role permissions, Admin overrides, audit records, optimistic concurrency and idempotent event handling are tested.
- Run Java/Maven tests against a disposable PostgreSQL service only. Flyway remains disabled by default; never migrate the user's local or production database as part of this work.

## 10. Open implementation inputs

The approved workflow is sufficiently defined to begin a standalone implementation. The following are not blockers for the design, but must be resolved without guessing during implementation/integration:

- Exact Sales assignment event/API contract and external reference format.
- Exact Warehouse allocation and availability/hold contract.
- Exact Quality final-inspection reference and result contract.
- Named Dispatch users, Admin delegates and action-specific permissions.
- Challan numbering format and actual company document layout.
- Actual transporter, vehicle and driver master data.
- Whether transport-run grouping needs a printable consolidated manifest in the first release (the approved per-shipment challan requirement remains mandatory).

Until sibling modules expose their contracts, use opaque references and test doubles. Do not silently merge branches or introduce cross-module foreign keys.
