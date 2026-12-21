# Purchases Management — Design

**Date:** 2026-12-21  
**Status:** Implementation design derived from the approved ERP baseline. Confirmed requirements and implementation proposals are labelled separately.  
**Branch:** `feature/purchase-management-java`

## Intent

Build the Purchases department capability that records suppliers, purchase orders and goods receipts. It must connect procurement records to the existing item and unit masters while preserving Warehouse as the single owner of inventory and stock movements.

## Confirmed requirements

- Purchases owns supplier records, purchase orders and goods-receipt records.
- Purchase details cover ordinary goods and paper/other direct-cost goods.
- Goods-receipt records retain the receipt stage; the source flow records a newly entered receipt as **Received**.
- Purchases does not own stock balances or post inventory movements. Warehouse owns inward entries and the authoritative stock ledger.
- Purchases and Warehouse records must be linkable in the later integrated workflow without creating duplicate stock.
- Installed Windows/Android clients access the secured Java API; the central database is accessible only from the backend.
- Admin actions and record creation/changes must be auditable. Individual accounts and role permissions remain enforced by the API.
- GST/e-invoicing/e-way bills, Tally/accounting integration and customer/supplier portals are outside the initial release.

## Implementation proposals (not new factory policy)

- Use a modular-monolith package `com.factoryerp.purchases` and an append-only first-release PO/receipt creation flow.
- Model Supplier, PurchaseOrder, PurchaseOrderLine, GoodsReceipt and GoodsReceiptLine as separate records with UUID primary keys.
- Classify each PO line as `STANDARD_GOODS` or `PAPER_OR_OTHER_DIRECT_COST`. The line may optionally reference an existing Item; its description remains required so direct-cost entries can be captured without inventing item masters.
- Reuse existing UnitOfMeasure and Item masters. When an item is selected, validate that the unit is active and a conversion exists for that item.
- Use generated PO/GR identifiers, supplier code uniqueness, positive decimal quantities, timestamps and optimistic versions.
- Record partial receipts and actual quantities as entered. Report outstanding quantity as ordered less received and explicitly flag over-receipt; do not silently discard or cap what physically arrived.
- Keep the receipt stage at `RECEIVED` for a recorded physical receipt. No inspection/acceptance, inventory valuation, purchase price, tax, payment or supplier reconciliation workflow is added in this increment.
- Do not create Warehouse inward or stock-ledger rows from Purchases. A later Warehouse integration must consume a received record exactly once and create its own inward/movement records.
- Add `purchases:read` and `purchases:write` permissions and grant them only to ADMIN initially. Do not grant access to all EMPLOYEE accounts or invent a Purchases Manager role before the department access matrix is approved.

## Scope

### Included

1. Supplier list, create, detail, update and active/inactive control.
2. Purchase-order list, create and detail, with supplier, dates, notes and multiple categorised lines.
3. Goods-receipt list, create and detail, with supplier reference, receipt date, stage and quantities by PO line.
4. Cumulative received/outstanding/over-received quantities.
5. API-side validation, permissions and audit events.
6. Versioned PostgreSQL migration, PostgreSQL-backed integration tests, a branch-specific CI workflow, module design and handover docs.

### Not included

- Warehouse stock posting, allocation, valuation, opening balances or stock adjustments.
- Purchase approvals, multi-stage requisitioning, formal PO amendment/revision workflow or vendor portal.
- Numeric purchase rates, discounts, GST/tax, freight allocation, bills, payments, ledgers or accounting exports.
- Goods quality inspection or acceptance decisions; Quality and Warehouse remain separate owners.
- Automatic supplier reconciliation or notification integrations.

## Data ownership and invariants

- A Purchase Order belongs to one active Supplier.
- Each PO line has a category, description, positive ordered quantity and active unit; item reference is optional and validated when supplied.
- A Goods Receipt belongs to one PO and refers only to its own PO lines.
- Each receipt line has a positive received quantity; one PO line appears at most once per receipt.
- Multiple receipts may be recorded against the same PO line; partial receipt is supported.
- Over-receipt is represented honestly as a negative outstanding quantity and a flag, rather than silently rejected or truncated. Factory disposition of over-receipt remains an open decision.
- Receipt creation is a Purchases record only; no stock movement is posted.
- Creation and supplier updates are audit logged with actor, timestamp, entity and before/after snapshots.

## API outline

- `GET/POST /api/purchases/suppliers`
- `GET/PUT /api/purchases/suppliers/{id}`
- `GET/POST /api/purchases/orders`
- `GET /api/purchases/orders/{id}`
- `GET/POST /api/purchases/receipts`
- `GET /api/purchases/receipts/{id}`

All endpoints require authentication plus their specific `purchases:read` or `purchases:write` authority. State-changing requests retain the existing session/CSRF design.

## Open factory decisions — not assumed

- Supplier field requirements, legal identifiers and supporting documents.
- Whether PO line price/rates and payment terms are needed in this release.
- Whether PO approval, issue/amendment states and who can approve them are required.
- Actual goods-receipt stages after physical receipt, including inspection/acceptance and reject handling.
- Handling, approval and stock disposition of over-receipt and short delivery.
- Department-role permissions for Purchases staff and CEO visibility.
- Exact Warehouse inward linkage and once-only handoff contract.
- Whether direct-cost lines require an accounting/cost-centre field.

## Security and operations

- No database access from Windows/Android clients.
- No secrets or real supplier records in source, tests, CI or documentation.
- No migration is applied to the user's local database; Flyway stays opt-in.
- Local-first operation and offline synchronisation remain system-level requirements. Purchase-order/receipt creation will use the central local API and must not invent an offline stock-posting shortcut.

## Acceptance

- Non-admin employee accounts without Purchases permissions receive 403; unauthenticated calls receive 401.
- Admin can create, list and update supplier masters; duplicate supplier codes are rejected case-insensitively.
- Admin can create and retrieve POs with both line categories, valid item/UOM references and decimal quantities.
- Receipt lines must belong to the chosen PO; partial receipts accumulate correctly; actual over-receipt remains visible and flagged.
- Every write has an audit event.
- No Purchases workflow writes Warehouse stock balances or movements.
- V1/V2 existing migrations and all existing Employee/Master Data tests remain green after V3.
