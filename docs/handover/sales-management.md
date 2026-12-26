# Sales Management — Handover

**Status date:** 2026-12-25  
**Module:** Sales Management — customer directory, Sales Orders and reusable Box Specifications  
**Current source branch:** `integration/full-erp-source-consolidation`  
**Base integration branch:** `integration/full-erp`  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Specification:** `docs/superpowers/specs/2026-12-21-sales-customer-directory-design.md`  
**Plan:** `docs/superpowers/plans/2026-12-21-sales-customer-directory.md`

## Parallel module ownership

The project is being developed in separate chats/branches. Do not overwrite another workstream.

- Employee & User Management: `feature/employee-user-management-java`
- Master Data & Warehouse Foundation: `feature/master-data-warehouse-foundation`
- Sales Management originated on `feature/sales-customer-management-java`; the current consolidated implementation is on `integration/full-erp`.

The earlier isolated-branch notes below describe the original customer-directory increment. They are historical; use the consolidated migration and integration checkpoints near the end of this handover as the current source of truth.

## Implemented in this increment

### Backend

- New Flyway migration: `V3__sales_customer_directory.sql`.
- New customer category enum: `CustomerCategory` (`PARAS`, `OTHERS`).
- New JPA entity/table: `SalesCustomer` / `sales_customers`.
- New repository with category, active/inactive and text search filters.
- New transactional service and REST controller.
- Search/list, read-by-ID, create, update and activate/deactivate endpoints.
- Optimistic version field; stale update attempts return conflict rather than overwriting newer data.
- Audit history records actor and before/after state for customer creation, edits and activation-state changes. Reuses the existing `/api/audit/SALES_CUSTOMER/{id}` endpoint.
- No customer seed data, hard-delete route, customer code, GST, contacts, address, rate, discount, credit or terms fields have been invented.

### API contract

| Method | Route | Permission | Purpose |
| --- | --- | --- | --- |
| GET | `/api/sales/customers?category=PARAS|OTHERS&active=true|false&q=...` | `sales:read` | Filter/search customers |
| GET | `/api/sales/customers/{id}` | `sales:read` | Read one customer |
| POST | `/api/sales/customers` | `sales:write` | Create name + category |
| PUT | `/api/sales/customers/{id}` | `sales:write` | Update name/category with expected version |
| PATCH | `/api/sales/customers/{id}/active` | `sales:write` | Activate/deactivate with expected version and optional reason |
| GET | `/api/audit/SALES_CUSTOMER/{id}` | `audit:read` | Read audit history |

Customer fields implemented in this increment: UUID, required trimmed name (maximum 150 chars), category (`PARAS`/`OTHERS`), active/inactive state, server timestamps and optimistic version. Names are not unique because no approved uniqueness rule exists.

### Permission boundary

The detailed Sales role/department matrix is still open. This increment grants `sales:read` and `sales:write` to the existing `ADMIN` role only. A user being in the SALES department does not automatically grant access. Do not add Employee/Sales permissions or new roles without the approved role matrix. The API enforces permissions server-side.

### Installed client proof of concept

Under `poc/flutter-client/` only:

- Separate Paras and Others screens in the home navigation.
- Screens shown only when the account has `sales:read`.
- Add/edit/deactivate/activate controls shown only with `sales:write`.
- Search and Active / Inactive / All filters.
- English and Hindi visible labels.
- API client/model for customer list and mutations.

The production client under `apps/client` remains untouched. The Flutter app is still a disposable POC, not a production release.

## Tests and verification

- Backend integration tests: `apps/api/src/test/java/com/factoryerp/sales/integration/SalesCustomerIntegrationTest.java`.
- PostgreSQL migration assertions: `apps/api/src/test/java/com/factoryerp/employee/migration/PostgreSql19FlywayMigrationTest.java`.
- Flutter customer model tests: `poc/flutter-client/test/sales_customer_models_test.dart`.
- Flutter separate-section widget test: `poc/flutter-client/test/sales_customer_pages_test.dart`.
- Flutter API-client contract test: `poc/flutter-client/test/erp_api_client_test.dart`.

GitHub Actions workflows were updated to include this Sales branch:
- `.github/workflows/employee-api-ci.yml`
- `.github/workflows/flutter-client-poc.yml`

**Verification checkpoint — 2026-12-21:**

- [Employee API CI run 50761881727](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761881727) passed. The workflow explicitly applied V1 and Sales V3 to its disposable PostgreSQL 19 database first, then completed the full Maven suite successfully.
- [Employee API CI run 50761622478](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761622478) passed with 16 tests, zero failures and zero errors. This included all four Sales customer integration tests, the Employee integration tests, wage tests and the PostgreSQL migration test.
- [Flutter client POC run 50761622325](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761622325): Flutter analysis and widget/API tests passed on Android and Windows. The Windows debug app build and artifact upload completed successfully. The Android debug APK build was still in progress at the latest status check; its upload is pending. Do not call the full Flutter workflow green until the Android build/upload completes.
- No live factory API round-trip, production deployment or physical Windows/Android device validation is claimed.

The earlier Java runs that failed because the integration tests raced migration setup are superseded by run 50761881727. The API workflow now has an explicit migration-first CI step; normal application configuration still disables Flyway by default.

## Migration safety and integration order

- The original isolated Sales customer-directory branch used V3. In the consolidated integration branch, customer-directory persistence is integrated through V13 and the new Sales Order/Box Specification foundation uses V18.
- Use the migration order in the consolidated `integration/full-erp` branch; do not transplant the isolated V3 migration or renumber migrations independently.
- The CI workflow uses a disposable PostgreSQL database. It is not the user's local database.
- Local defaults remain `ERP_FLYWAY_ENABLED=false` and `ERP_JPA_DDL_AUTO=none`. No factory/local database migration has been run.
- PostgreSQL/Flyway compatibility must be verified in disposable CI before any real database migration.

## Remaining stop point — Production and Dispatch integration gates

The Sales Order and Box Specification schema, APIs and Flutter POC screens are now implemented on the consolidated integration branch. The remaining work is cross-module integration; do not silently add unapproved lifecycle or commercial rules.

1. **Production:** authoritative Sales Order and selected Box Specification version links are now implemented for newly created Job Cards. Existing legacy Job Cards retain their string references and remain unbackfilled; a controlled historical reconciliation is still separate work.
2. **Warehouse:** Sales must not maintain stock balances or reserve/allocate stock itself. Warehouse owns finished-stock allocation and linked reservation release.
3. **Dispatch:** implement Sales-owned Dispatch Request creation/assignment using the existing Dispatch shipment contract; support multiple shipment records per order without recreating Sales Orders.
4. **Delivery closure:** Sales customer delivery confirmation remains separate from Dispatch factory-exit/transporter status. Order closure needs the approved full-quantity and discrepancy-disposition rules.

The current Sales implementation deliberately supports one selected Box Specification version per order, an initial DRAFT state, quantity/due-date amendments with reason, and immutable snapshots. Detailed status transitions, order numbering policy, commercial rate/value fields, permitted specification overrides, actual factory specification attributes and role/delegate grants remain open. Paras and Others have separate customer and order screens backed by the shared Sales records.

## Next action after the current increment

Continue with the next non-overlapping Sales integration gate after checking the latest Production and Dispatch contracts. Do not add a Production FK/backfill or a Sales Dispatch Request schema until its contract and migration ordering are reconciled with the current consolidated branch.
## Integrated Sales Orders and Box Specifications — 2026-12-25

**Current branch:** `integration/full-erp`  
**Current source checkpoint:** [8de2402](https://github.com/mittalshaurya/-factory-management-erp/commit/8de24029d53d92c92d4f06e471fb17c460842e2a)

The consolidated branch now includes the Sales Order and reusable Box Specification foundation, API and installed Flutter POC screens.

### Database and backend

- V18 creates `sales_box_specifications`, append-only `sales_box_specification_versions`, `sales_orders` and append-only `sales_order_versions`.
- Box Specification attributes remain a flexible JSONB object. No factory dimensions, tolerances, units, pricing or commercial rules have been invented.
- API endpoints support list/get/create/version history for Box Specifications and list/get/create/amend/revision history for Sales Orders.
- New orders begin in DRAFT. Amendments require a reason, preserve an immutable snapshot and use optimistic locking.
- Create/amend/version actions write central audit events in the same transaction.
- New Sales Order and Box Specification permissions remain ADMIN-only. The detailed Sales role/delegate matrix is still open.

### Flutter POC

- Added separate Paras and Others Sales Order screens with group-scoped active customer selection, latest Box Specification version and active unit selection; DRAFT order creation; quantity/due-date amendment with mandatory reason; revision history; and status filtering.
- Added Box Specifications screen with search, create, flexible JSON-object attributes, append-version with a reason, and version history.
- Added permission-gated home navigation for the new Sales permissions.
- Added API models/client methods and English/Hindi labels.
- The screens intentionally do not expose confirmation/release/cancellation, Dispatch requests, customer delivery, pricing or order-driven stock allocation.

### Tests and verification

- Added Flutter API contract tests and screen widget tests, plus backend API/schema integration test source.
- Tests and builds were not run because the user's CI credit limit remains unavailable. No local/production migration, deployment or physical Windows/Android validation was performed.
- Commits use `[skip ci]`; no passing CI status is claimed.
- This is implemented source, not a verified or production-ready Sales workflow.

### Remaining integration gates

- Newly created Production Job Cards now store authoritative Sales Order and selected specification-version IDs through a read-only Sales contract. Legacy Job Cards are preserved without guessed backfill.
- Sales-owned Dispatch Request creation/cancellation and Dispatch handoff are implemented. Sales creates the request; Dispatch creates the shipment from that request and records the shipment link back to Sales.
- Detailed order status transitions, numbering policy, commercial rate/value fields, permitted specification overrides, actual factory specification attributes and Sales role/delegate grants remain open.


## Sales → Production Job Card integration — 2026-12-25

**Source checkpoint:** [267c959](https://github.com/mittalshaurya/-factory-management-erp/commit/267c95916e40fb3a7f83c3c34cf7a2e98ab7ce87)

The consolidated branch now links newly created Production Job Cards to the Sales-owned order and selected immutable Box Specification version.

- Production selects an existing Sales Order through `GET /api/production/sales-orders`; the endpoint is permission-gated by `production:job-cards:manage`.
- Job Card creation accepts the Sales Order ID and planned quantity only. Sales supplies the canonical order number, customer, selected specification version/snapshot, quantity unit and due date through an internal read-only contract.
- One Sales Order can be linked to multiple Job Cards. No unapproved aggregate quantity allocation or release-status rule was added.
- V19 adds nullable scalar Sales IDs without cross-module foreign keys. Existing Job Card string references and snapshots remain intact and are not backfilled.
- Production Flutter POC now selects Sales Orders and no longer asks operators to manually type the specification snapshot or quantity unit.
- Tests were added but not run. No migration, build, deployment or physical device validation was performed.

## Sales Order amendments and Production review — 2026-12-25

**Source checkpoint:** [af6b12c](https://github.com/mittalshaurya/-factory-management-erp/commit/af6b12cf62b2c9181d53aef5f957e899e6caa191)

- Every Sales Order amendment now calls the Production-owned change port in the same database transaction.
- Production flags all Job Cards linked by Sales Order ID for review and records the pending Sales revision. Each affected Job Card receives an audit event.
- Legacy Job Cards whose string reference exactly matches the previous/current Sales Order number are also flagged; their historical references and specification snapshots are not rewritten and their scalar IDs remain NULL.
- Production can acknowledge review with a required note. This records the reviewed revision, actor, time and note and clears the pending flag, without silently changing the Job Card's quantity or production specification snapshot.
- The Sales amendment remains versioned and immutable. The original Job Card production basis remains preserved.
- Backend integration and Flutter model tests were added but not run. No migration or deployment was performed.


## Sales customer delivery confirmation and order closure — 2026-12-25

**Original working branch:** `feature/sales-delivery-confirmation` (based on `integration/full-erp`).  
**Current implementation checkpoint:** V22 migration and Sales/Dispatch delivery-confirmation API source are added; this branch is not merged into the integration branch.

- Dispatch remains authoritative for factory exit, actual loaded quantity and transporter delivery updates. Sales reads a read-only Dispatch snapshot through `DispatchDeliveryLookup`; Sales does not query or update Dispatch tables directly.
- Sales records customer-side delivery outcome, delivered quantity, customer confirmer, confirmation time, optional evidence reference and customer findings. Confirmation is rejected until Dispatch has recorded factory exit and a positive actual loaded quantity.
- Customer confirmation is separate from transporter status. A transporter `DELIVERY_REPORTED` update does not close a Sales Order.
- Sales confirmation and Admin discrepancy dispositions are append-only revision records. Dispatch transporter-side findings remain in Dispatch; Sales customer-side findings remain in Sales. Admin resolution records a disposition, quantity accounted for, reason and optional reviewed-evidence reference.
- Sales Order closure requires every active Dispatch Request to have a Dispatch-created shipment and a current customer confirmation; no failed, refused or return-reported outcome may be outstanding; every partial/delivery discrepancy must have an Admin resolution; and delivered plus explicitly dispositioned quantity must equal the full Sales Order quantity. Closing appends a Sales Order version and audit event.
- Existing Sales order permissions remain Admin-only. No role/delegate permissions were broadened.
- `FAILED` and `REFUSED` outcomes require an Admin disposition before a follow-up Sales Dispatch Request can be created. The order remains open until the replacement shipment is customer-confirmed or an explicit quantity disposition accounts for the outstanding amount. `RETURN_REPORTED` and any unresolved customer-return record block closure and follow-up dispatch until Warehouse receipt, independent Quality inspection and Admin disposition are complete.
- Added V22, `DispatchDeliveryLookup`, its Dispatch-owned adapter, Sales service/controller endpoints and integration-test source. The test covers pre-factory-exit rejection, transporter update not closing the order, two-shipment confirmation, partial-delivery Admin disposition and final order closure.
- Tests/builds were not run because CI usage remains deferred. No Flyway migration was applied to a local or factory database, and no deployment occurred.
- The Flutter Sales Orders POC now exposes customer delivery outcome/evidence capture and Admin discrepancy disposition in the Dispatch Requests dialog; English/Hindi labels and API/widget test source have been added. These client tests have not been run.

**Remaining integration gates:** the approved Admin/delegate authority for partial dispatch is not fully implemented (current check is Admin-only), and post-allocation quantity-change approval remains open. Run the backend PostgreSQL/Flyway integration tests and Flutter analyze/widget/build suites when CI capacity is available; no migration or deployment is authorized by this checkpoint.


## Customer return receipt and Quality disposition — V23, 2026-12-25

**Source branch:** `integration/full-erp-source-consolidation` (consolidates `feature/sales-delivery-confirmation`; original draft PR #18 remains open and unmerged).

- Sales reports a customer return against a specific Sales Dispatch Request and its confirmed Dispatch shipment. The report records requested whole-box quantity, customer findings and optional evidence. Reporting a return after order closure reopens the Sales Order to DRAFT with a new immutable order version; an unresolved return blocks further Dispatch Requests and order closure.
- Warehouse receives original QR box codes only when each code has an immutable Warehouse ISSUE movement for the linked Dispatch shipment. A physical box can be linked to only one customer return. Receipts are recorded per box and remain PENDING_QUALITY until an independent Quality decision.
- Quality inspects returned receipts through its own append-only inspection record. APPROVED, HELD and REJECTED are separate outcomes. Warehouse posts an immutable `RETURN_IN` stock movement only for APPROVED; HELD/REJECTED add no available stock.
- Sales Admin resolves a fully received and Quality-inspected return as CREDIT or REDELIVER. CREDIT accounts the returned quantity commercially. REDELIVER requires every returned box to pass Quality and creates a follow-up Sales Dispatch Request for the returned quantity; the request ID is recorded in a second immutable resolution revision. Both outcomes are audited and append-only.
- The original dispatched finished-box QR and original ISSUE movement are never reactivated or rewritten. Quality-approved `RETURN_IN` increases the Warehouse item/location stock ledger and creates a new available finished-box QR linked to the return receipt; the original QR remains DISPATCHED and is never reactivated. Warehouse creates a fresh, uniquely identified returned-box QR and a return batch only after Quality approval; the original dispatched QR and ISSUE movement remain immutable. The new QR is eligible for ordinary Warehouse allocation and Dispatch.
- Added V23 migration, Sales-owned return lookup, Warehouse receipt/return-stock port and adapter, Quality return-inspection service/API, Sales report/resolution APIs, and English/Hindi POC tabs/dialogs for Sales, Warehouse and Quality. API/integration test source was added.
- Existing role grants were reused; no permissions or role matrix were broadened.
- Tests/builds have not been run because CI usage remains deferred. V23 has not been applied to a local or factory database. No deployment or merge occurred.

**Remaining integration/verification gates:** partial-dispatch approval currently accepts Admin only; the approved delegate list/role assignment remains undefined. Post-Warehouse-allocation quantity-change request/approval is not implemented. Run Flyway/PostgreSQL integration tests and Flutter analyze/widget tests when CI capacity is available; then validate that a Quality-approved return receives exactly one fresh QR and is eligible for the normal Warehouse allocation path.

## 2026-12-26 — Post-start Sales Order cancellation operational hold (V25)

- Added an Admin-authorised Sales endpoint, `POST /api/sales/orders/{id}/cancel`, requiring a reason and limited to orders with linked Production already started.
- The immutable Sales cancellation record snapshots linked Job Cards, available WIP, finished-box counts, active reservations and Dispatch shipments. Sales Order and active Sales Dispatch Requests become CANCELLED in the same transaction as module-owned holds.
- Closed/already-cancelled orders, open customer returns and any factory-exited Dispatch shipment block the command. If no Job Card exists, the cancellation completes without a Production Manager decision and pre-exit Dispatch shipments/reservations are cancelled/released. If Job Cards exist, they are held pending the Production Manager's stop-or-buffer decision.
- The Sales Orders POC now warns that affected WIP, finished boxes and reserved stock become non-allocatable and are not automatically released, scrapped or reassigned. English/Hindi copy and API/widget test source were added.
- The Production Manager's stop-or-buffer decision and module-owned hold resolution are implemented in V26. Related-cost treatment and actual raw-material consumption/unused-material disposition remain open; finished goods remain subject to Quality status before allocation.
- V25 and all new source/tests are on `integration/full-erp-source-consolidation`. No tests/builds/CI were run, no migration was applied to a database, and no deployment occurred.

## 2026-12-26 — Production Manager disposition after Sales Order cancellation

- Sales can cancel an order regardless of whether Production has started, subject to the existing closed-order and unresolved-return safeguards.
- Sales cancellation does not automatically cancel the Production Job Card. The order is cancelled and linked Production/stock/Dispatch records are temporarily held.
- The Production Manager must choose either to stop production and transfer eligible WIP/finished goods to general buffer stock, or continue production as general buffer stock. Output must not remain allocated to the cancelled Sales Order.
- The decision endpoint and Warehouse/Dispatch resolution are implemented in V26. Raw-material consumption and unused-material reconciliation remain incomplete; no raw-material return is fabricated.

## 2026-12-26 — Controlled Finished Good mapping and BOM

- Added a controlled Box Specification Production Mapping action at `POST /api/sales/box-specifications/{id}/production-mapping`.
- The mapping is stored in the existing immutable Box Specification version attributes; no duplicate product or BOM master table was introduced.
- Each mapping requires an active Master Data item classified as Finished Good with base unit `BOX`, plus 1–100 active Raw Material lines. BOM quantity is per finished box and each line must use the Raw Material item's exact base unit. Duplicate Raw Material lines are rejected.
- Generic Box Specification edits cannot overwrite or remove the controlled Finished Good/BOM attributes. Mapping changes append a new immutable specification version and are audited.
- Existing Sales Orders retain their original immutable specification version. To use a newly mapped version, an authorised Sales user must amend the open Sales Order to the new version; Production review is triggered by the existing amendment workflow.
- New Job Cards are blocked until the selected specification version has a valid Finished Good mapping and non-empty BOM. Sales Order quantity must be in BOX.
