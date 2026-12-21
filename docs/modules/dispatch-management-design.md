# Dispatch Management — Module Design and Handover

**Status:** Standalone domain-policy slice in progress. Persistence, REST API and client delivery are blocked pending the database/schema and role-permission decisions recorded below.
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

- PostgreSQL/MySQL/other production database decision remains unresolved in the canonical requirements. No production database engine is selected by this branch.
- No Dispatch schema, JPA entities, Flyway migration, repositories, persistence endpoints or permission seed are created until the user approves the database/schema direction.
- Admin/delegate role assignment and permission codes must be reconciled with the shared access-control model before endpoints are enabled. The current domain authority enum is not an authorisation check.
- Transporter, vehicle and driver master field lists and numbering rules are not invented.
- Delivery Challan numbering/template, statutory GST/e-way-bill behaviour and printer integration remain unimplemented.
- Exact critical/minor inspection criteria are owned by Quality/factory rules and are not guessed.
- Flutter Windows/Android Dispatch screens and offline sync are deferred until stable API and permission contracts exist.
- Cross-module API calls and foreign keys are deferred until Sales, Warehouse and Quality publish their integration contracts.

## 7. Verification and handover

The next coding checkpoint is the pure-Java policy tests plus the existing API regression suite on a disposable CI database. No local/factory database migration or production deployment is permitted by this work.
