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
