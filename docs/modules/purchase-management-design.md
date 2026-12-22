# Purchases Management — Module Design

**Feature branch:** `feature/purchase-management-java`  
**Status:** Implementation is in progress; see the handover for the latest CI status.  
**Detailed decision record:** `docs/superpowers/specs/2026-12-21-purchase-management-design.md`

## Responsibility

Purchases owns supplier records, purchase orders, purchase-order lines and goods-receipt records. Warehouse owns physical stock balances, inward posting, movements and location balances. A Purchases receipt is evidence that a delivery was recorded; it is not a Warehouse posting.

## Functional scope

1. Supplier master: list, create, view, update and activate/deactivate.
2. Purchase orders: create, list and view orders with multiple categorised lines.
3. Line categories: `STANDARD_GOODS` and `PAPER_OR_OTHER_DIRECT_COST`.
4. Goods receipts: create, list and view receipts against one purchase order.
5. Receipt quantity visibility: aggregate delivered quantity across receipts, calculate outstanding quantity and show an over-received flag.
6. Audit records and server-side permission checks for all state-changing operations.

## API

| Method | Route | Purpose |
|---|---|---|
| GET | `/api/purchases/suppliers` | List suppliers |
| POST | `/api/purchases/suppliers` | Create supplier |
| GET | `/api/purchases/suppliers/{id}` | View supplier |
| PUT | `/api/purchases/suppliers/{id}` | Update supplier |
| GET | `/api/purchases/orders` | List purchase orders |
| POST | `/api/purchases/orders` | Create purchase order |
| GET | `/api/purchases/orders/{id}` | View order and cumulative quantities |
| GET | `/api/purchases/receipts` | List receipts; optional `purchaseOrderId` filter |
| POST | `/api/purchases/receipts` | Record received goods |
| GET | `/api/purchases/receipts/{id}` | View receipt |

All endpoints require authentication and `purchases:read` or `purchases:write`. The V3 migration grants these two permissions to ADMIN only; the department-role access matrix is not yet approved.

## Data and validation boundaries

- Supplier codes are normalised and unique without regard to case.
- Purchase orders require an active supplier.
- PO lines have positive decimal quantities and an active unit of measure. Optional item references must be active and have a configured item/unit conversion.
- A goods receipt must reference lines belonging to the selected order; the same PO line cannot be repeated in one receipt.
- Partial delivery is supported. Over-receipt is retained as entered and surfaced by a negative outstanding quantity plus a flag; disposition requires factory policy.
- A newly recorded receipt is labelled `RECEIVED`.
- Purchases does not insert stock ledger or Warehouse inward rows.

## Schema

- V3: `suppliers`, `purchases:read`, `purchases:write`.
- V4: `purchase_orders`, `purchase_order_lines`, `goods_receipts`, `goods_receipt_lines` and generated document-number sequences.

Both migrations are additive. Flyway remains opt-in, and this work does not apply migrations to the user's local or production database.

## Not in initial scope

Purchase approvals, formal requisitions, PO amendment/version workflow, purchase rates, discounts, GST, freight apportionment, bills, payments, accounting integration, supplier portal, inspection/acceptance decisions and Warehouse stock posting.

## Decisions still required from the factory

- Supplier legal fields and mandatory evidence.
- Whether PO rates/payment terms are required.
- Who creates, approves, issues and amends POs.
- Final goods-receipt stages and Quality inspection handoff.
- Short delivery and over-receipt disposition.
- Purchases department role grants and CEO/management visibility.
- Exact once-only handoff to Warehouse inward.
- Cost-centre requirements for direct-cost purchase lines.

See the detailed design record for the difference between approved requirements and implementation proposals.


## Client POC and independent operation — 2026-12-22

The feature branch now includes a permission-gated Purchases area in the disposable Flutter Windows/Android client POC.

- Supplier list, create, edit and active/inactive actions.
- PO creation with multiple lines, the two approved line categories, optional Item Master linkage and valid UOM selection.
- PO details with ordered, received, outstanding and over-received quantities.
- Goods receipts with multiple PO lines per receipt, partial delivery and receipt history/details.
- English/Hindi labels.
- Navigation and write controls are gated by Purchases permissions; the API still enforces all access and validation.

**Independence boundary:** Purchases can maintain its own supplier, PO and goods-receipt records without unfinished operational department modules. It reuses only shared ERP foundations (authentication, permissions, audit and Master Data items/UOM). It neither creates Warehouse stock nor decides Quality acceptance. Warehouse/Quality/other operational handoffs are deferred integrations, not prerequisites for independent Purchases work.

## Verification update — 2026-12-22

- Full Java 25 / PostgreSQL 19 API CI run [#22](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011218476) passed on commit 7fcc698eed70abc8aa32110b3a6936708a778261: 33 total API tests passed; 15 Purchases integration tests passed.
- Latest API run for branch head d813c238f480c6e1fc2cdaaeb7a85500763b0fed: [run #26](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011867325), in progress when recorded.
- Flutter branch trigger, Master Data test isolation, Purchases model/page tests and POC screens have been added. Latest Flutter run for branch head: [run #112](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011867304), in progress when recorded. Do not claim Windows/Android tests or debug builds pass until the workflow finishes successfully.

The POC is not a production installer. No local/production migration, deployment or merge has been performed.
