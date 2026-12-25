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

Sales Orders are the next integrated Sales increment, not part of the initial customer-directory implementation. The Comprehensive Decision Pack was approved as the working default on 2026-12-14. Its adopted order/workflow rules are recorded below; they supersede the earlier statement that all order rules were still open.

Cross-module interfaces required to continue:
1. Master Data must expose the item/product/specification references that Sales orders should select and snapshot.
2. Production must expose the Job Card creation/link contract.
3. Warehouse must own stock availability/allocation; Sales must not create duplicate stock balances.
4. Dispatch must expose the shipment/dispatch assignment contract when that module is ready.

Do not block the standalone customer directory on those modules, but stop Sales order/integration work before inventing their fields or endpoints.

## Sales Orders and cross-module workflow — adopted defaults (2026-12-14)

The following are approved working defaults from the Factory ERP Comprehensive Decision Pack and must be used when implementing the integrated Sales Order increment:

- Keep Paras and Others as separate Sales sections/screens backed by shared customer and order records plus an explicit category/group field.
- One Sales Order may link to multiple Production Job Cards; each Job Card belongs to exactly one Sales Order.
- Production creates/accepts a Job Card when it takes the order into planning. A Job Card remains unreleased until required materials are available.
- Maintain reusable box-specification masters. Store the selected specification version/snapshot on each order and Job Card. Sales may enter permitted order-level values; changes after Production has relied on the specification require a versioned amendment and Production review.
- Sales Order changes after Job Card creation are versioned amendments. Preserve the original order version and flag affected Production jobs; never silently rewrite the production basis.
- Retain basic order rate/value fields where needed. Detailed costing, accounting, GST and Tally integration remain later-phase items.
- Cancellation after production begins is a controlled status change. Retain and separately disposition WIP, finished boxes, reserved stock and related costs.
- Support multiple Dispatch/shipment records against one Sales Order.
- Sales creates a Dispatch request when shipment planning begins and assigns it to Dispatch. Dispatch receives existing order details and required quantity; it must not recreate or manually re-enter the Sales Order.
- Warehouse owns finished-stock allocation. Partial-dispatch approval applies to a specific shipment and quantity with a reason; every later partial shipment requires fresh approval.
- If Sales cancels before loading, Warehouse releases the reservation through a linked stock transaction. Admin approval is required only when a shipment or exception is already in progress.
- Sales records customer delivery confirmation separately from transporter/factory-exit completion. The Sales Order closes only when the full quantity is accounted for, customer delivery is confirmed and discrepancies are resolved or explicitly dispositioned.

Implementation inputs that remain intentionally open:
- Exact source-form fields and measurement attributes for the reusable box-specification master; do not invent factory measurements, units or tolerances.
- Exact permitted order-level specification overrides and which changes require Production review.
- Exact commercial rate/value fields and calculation rules; do not add GST, discount, payment or costing rules.
- Detailed Sales Order status transition matrix and Admin/delegate permission grants.
- Exact linkage payload from Sales Dispatch request to the existing Dispatch shipment workflow.

## Sales Order and Box Specification schema foundation — implemented

Shaurya approved creation of the Sales Order and reusable Box Specification tables on 2026-12-25. The additive PostgreSQL migration is `V18__sales_orders_and_box_specifications.sql` on `integration/full-erp`.

Created records:
- `sales_box_specifications`: reusable specification identity/code/name and active state.
- `sales_box_specification_versions`: append-only versioned `attributes` JSONB snapshots. No dimension names, measurement units, tolerances or values are seeded or assumed.
- `sales_orders`: order number, customer, Paras/Others group snapshot, selected Box Specification version, positive order quantity, selected unit, due date, notes, initial `DRAFT` state, actor/timestamps and optimistic-lock version.
- `sales_order_versions`: append-only complete order snapshots, version number, change reason, actor and timestamp. Database triggers reject update/delete of historical version rows.
- Four action-specific permissions were added for specification/order read/write. They are granted to ADMIN only until the Sales role/delegate matrix is approved.

The current schema stores one selected Box Specification version per Sales Order, matching the approved order-to-specification snapshot workflow. Multiple Job Cards can still refer to the same Sales Order. Multi-specification order lines have not been assumed.

### Implemented API surface

Box Specifications:
- `GET /api/sales/box-specifications?active=&q=` — list/search reusable specification masters and their latest version.
- `GET /api/sales/box-specifications/{id}` — retrieve a specification master and latest version.
- `GET /api/sales/box-specifications/{id}/versions` — retrieve immutable version history.
- `POST /api/sales/box-specifications` — create a specification master and initial version.
- `POST /api/sales/box-specifications/{id}/versions` — append a new version with a required reason and optimistic version check.

Sales Orders:
- `GET /api/sales/orders?group=&status=&customerId=` — list/filter orders.
- `GET /api/sales/orders/{id}` — retrieve an order.
- `GET /api/sales/orders/{id}/versions` — retrieve immutable order revision history.
- `POST /api/sales/orders` — create an order in the initial DRAFT state.
- `PUT /api/sales/orders/{id}` — amend order details; a reason is required, the previous snapshot is preserved, and optimistic locking prevents stale updates.

The API validates active customer, group/category match, active unit and active specification version on order creation. Historical references may remain in use when amending an existing order without changing those references. Every create/amend/version action writes an audit event in the same transaction. The new read/write permissions remain ADMIN-only. No confirmation, release, cancellation, dispatch-request or delivery state transition is exposed.

Still deferred:
- Production Job Card authoritative Sales Order and selected Box Specification version references; existing string references/history remain untouched.
- Sales Dispatch Request persistence and the Sales-to-Dispatch handoff contract.
- Warehouse-owned finished-stock allocation/reservation handoff and linked cancellation release.
- Detailed status transitions beyond initial DRAFT, order numbering format, commercial rate/value fields, permitted specification overrides and role/delegate grants.
- Real factory specification attributes, measurements, units and tolerances. These must come from the source form/master data; the JSONB attributes remain unseeded.

No local/production database migration, tests, builds or deployment were run. The migration is committed but remains unverified until disposable PostgreSQL CI is available.

## Acceptance criteria

1. Admin can create, list, search, update and deactivate customer records.
2. Paras and Others can be queried/rendered as independent sections.
3. Active and inactive records can be filtered without deleting history.
4. An EMPLOYEE account assigned to the Sales department is still forbidden until explicitly granted the relevant permission.
5. Invalid names/categories return validation errors.
6. Create/update/activation changes have audit history with before/after values and actor.
7. Concurrent edits are protected by optimistic locking.
8. CI applies the migration only to its disposable PostgreSQL service; local Flyway remains disabled by default.

## Remaining inputs for later Sales phases

- Detailed Sales Order status transition matrix, order numbering policy, order lines/multiple specifications per order, commercial rate/value fields and permitted specification overrides.
- Actual factory Box Specification dimensions, measurement units and tolerances; do not seed guessed values.
- Sales role/delegate permission matrix.
- Production Job Card authoritative Sales Order/specification-version link and amendment-review contract.
- Sales Dispatch Request fields, assignment/handoff and multiple-shipment relationship with Dispatch.
- Warehouse allocation/reservation and cancellation-release contract.
- Customer delivery confirmation and order-closure/discrepancy rules.


## Flutter Sales Order and Box Specification screens — implemented source

The consolidated `integration/full-erp` branch now includes the installed Flutter POC screens and API client integration.

- Separate Paras and Others Sales Order screens: group-scoped active customer selection, DRAFT creation, active Box Specification version and unit selection, due date, quantity/due-date amendment with a required reason, status filter and immutable revision history.
- Box Specifications screen: search, create a reusable specification, enter flexible JSON-object attributes, append a version with a required reason, and view version history.
- Main navigation is permission-gated by the new Sales-specific read/write permissions. They remain ADMIN-only.
- The UI deliberately does not invent factory dimension fields or expose unapproved order status transitions, commercial terms, Dispatch or Production handoffs.
- Added Flutter model/API-client tests and read-only widget tests.

The source was not formatted/analyzed/tested/built in this increment. No Java/Flutter tests, migrations, local database changes, deployments or device validation were run. CI remains skipped.