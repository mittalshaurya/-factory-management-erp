# Sales Customer Directory — Design

**Date:** 2026-12-21  
**Status:** First independent Sales increment; based on the approved Paras/Others separation and existing platform rules. Unconfirmed customer fields and order workflows remain open.

## Goal

Deliver the part of Sales Management that does not depend on the unfinished Master Data, Warehouse, Production or Dispatch modules: a maintainable customer directory with visibly separate Paras and Others sections.

## Approved scope and boundaries

- Paras and Others are separate Sales sections with their own screens.
- Customer records belong to the Sales domain. The Phase 2 Master Data increment explicitly excludes customer masters.
- Use the existing Java 25, Spring Boot 4.2.0, Maven and PostgreSQL API.
- Client devices use the secured backend API; they never connect to PostgreSQL.
- All create, update and activation-state changes are audited with actor and before/after values.
- No hard-delete operation. Customers are deactivated so references can remain valid.
- Do not seed factory customer data or invent customer codes, contact fields, addresses, GST details, credit limits, rates or customer-specific rules.
- No extra role is added. Until a finer Sales role/department permission matrix is approved, the first increment grants `sales:read` and `sales:write` only to the existing ADMIN role. A Sales department employee does not receive access by department assignment alone.

## Customer fields in this increment

| Field | Rule |
| --- | --- |
| id | System-generated UUID |
| name | Required, trimmed text, max 150 characters |
| category | Required: PARAS or OTHERS |
| active | Defaults true; changed through activation endpoint |
| createdAt / updatedAt | Server-maintained timestamps |
| version | Optimistic-lock version |

Customer name is not made unique because no uniqueness policy has been approved. The Paras/Others classification is explicit and is never inferred from a name.

## API contract

- `GET /api/sales/customers?category=PARAS|OTHERS&active=true|false&q=...` — search/list within the selected section and status.
- `POST /api/sales/customers` — create a customer.
- `PUT /api/sales/customers/{id}` — update name/category.
- `PATCH /api/sales/customers/{id}/active` — activate/deactivate with optional reason.
- `GET /api/audit/SALES_CUSTOMER/{id}` — reuse the existing Admin audit history endpoint.

Permissions:
- `sales:read`: Admin only initially.
- `sales:write`: Admin only initially.
- Existing `audit:read` controls access to audit history.

## Data integrity and audit rules

- Reject blank names, names beyond 150 characters, and categories other than PARAS/OTHERS.
- Trim names at the service boundary.
- Preserve deactivated rows and their UUIDs; no delete endpoint exists.
- Every successful create/update/activate/deactivate records the acting account and a before/after snapshot in the same database transaction.
- Use optimistic locking to reject stale concurrent edits rather than silently overwriting another update.
- Keep list filtering deterministic and parameterised.

## Explicitly blocked / not in this increment

Sales orders, quotations, order lines, box specifications, amendments/revisions, pricing, customer-specific terms, order-to-job-card links and dispatch assignment are not created here. The Miro order-flow reference describes a sales order number, box specification, quantity and due date, but it is a design reference rather than a fully approved form/schema. The customer/order fields and rules need a confirmed source form or user approval before an order schema is created.

Cross-module interfaces required to continue:
1. Master Data must expose the item/product/specification references that Sales orders should select and snapshot.
2. Production must expose the Job Card creation/link contract.
3. Warehouse must own stock availability/allocation; Sales must not create duplicate stock balances.
4. Dispatch must expose the shipment/dispatch assignment contract when that module is ready.

Do not block the standalone customer directory on those modules, but stop Sales order/integration work before inventing their fields or endpoints.

## Acceptance criteria

1. Admin can create, list, search, update and deactivate customer records.
2. Paras and Others can be queried/rendered as independent sections.
3. Active and inactive records can be filtered without deleting history.
4. An EMPLOYEE account assigned to the Sales department is still forbidden until explicitly granted the relevant permission.
5. Invalid names/categories return validation errors.
6. Create/update/activation changes have audit history with before/after values and actor.
7. Concurrent edits are protected by optimistic locking.
8. CI applies the migration only to its disposable PostgreSQL service; local Flyway remains disabled by default.

## Open inputs for the later Sales Orders increment

- The actual Sales order form and all required header/line fields.
- Whether Paras and Others have different order forms or different rules beyond separate screens.
- Approved customer identity/contact/billing fields.
- Box specification source and versioning rules.
- Approved order amendment/revision and dispatch assignment rules.
