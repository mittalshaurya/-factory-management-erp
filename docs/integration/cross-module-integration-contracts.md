# Factory ERP — cross-module integration contracts

Status: source-consolidation checkpoint, 2026-12-26. Updated with Quality finished-box disposition, Production bundle-output validation, Maintenance spare-parts integration and Production Job Card validation for Quality reports. This document records observed repository behaviour and the next integration contracts. It does not approve new database schemas or change the approved department ownership model.

## Ownership boundaries

- Purchase Management owns suppliers, purchase orders and goods receipts.
- Warehouse Management owns inward checks, stock balances, reservations, movements and stocktakes.
- Quality Management owns inspection records, dispositions and quality decisions.
- Production Management owns job cards, production execution and downtime.
- Maintenance Management owns breakdowns, repairs and technician work.
- Sales Management owns customer records, Sales Orders, immutable Box Specification versions and Sales Dispatch Requests.
- Dispatch Management owns loading, transporter, dispatch checks and dispatch execution.
- Admin Management owns system-wide audit/oversight; it does not replace department source records.

Cross-department visibility is read-only unless a separately approved action grants write authority. A module must not create a second authoritative copy of another module's records.

## Implemented in this integration branch

### Purchase goods receipt → Warehouse physical inward

Warehouse inward requests already carry `goodsReceiptId` and `goodsReceiptLineId`. The integrated Warehouse service now validates those identifiers through a read-only `PurchaseGoodsReceiptLineLookup` integration port. Purchase implements the port in `PurchaseGoodsReceiptLineLookupAdapter`, keeping the Warehouse service independent of Purchase persistence classes:

1. The goods-receipt line must exist.
2. The line must belong to the supplied goods receipt.
3. The Warehouse item must match the item on the Purchase Order line.
4. The source unit must match the Purchase Order line unit.
5. The source quantity must match the quantity recorded by Purchase on that goods-receipt line.
6. A goods-receipt line may have only one Warehouse inward record.

This uses the existing Purchase and Warehouse tables; no new schema or migration is introduced. The inward remains `AWAITING_QUALITY`. It does not create an `INWARD` stock movement and does not make stock available. Quality disposition and posting the accepted quantity to the Warehouse ledger remain separate.

The Warehouse integration test fixtures have been changed to create real suppliers, purchase orders and goods receipts through the Purchase API rather than using fabricated receipt UUIDs. Tests have not been run because CI credits are deferred.

### Production Job Card identity → Quality job-level reports

- Quality job-level report submission resolves the supplied Job Card number through the Production-owned `ProductionJobCardLookup` port.
- Unknown Job Card references are rejected before a Quality report is stored. The canonical Production Job Card number is persisted and included in the audit event.
- Production owns the Job Card and its identifier; Quality owns the report and observations. Quality does not query Production repositories or create a duplicate Job Card record.
- This is a read-only reference validation only. It does not infer Quality clearance, require a particular set of report forms, or change the special-attention/admin-review workflow.
- No schema, migration or cross-module foreign key was added. A Quality integration test covers unknown Job Card rejection; tests remain unrun.

### Production finished-box output → Warehouse batch and QR registration

- Warehouse has a finished-box batch registry and individual box QR identifiers. Each batch is linked to a Production Job Card reference, a Master Data Item and a Warehouse storage location.
- The Production-owned `ProductionFinishedBoxOutputLookup` locks and validates the referenced Job Card and returns its recorded bundle output. Warehouse rejects cancelled/missing Job Cards, Job Cards without recorded bundles, and any batch that would make cumulative Warehouse receipts exceed Production's recorded output (25 boxes per bundle).
- The batch/box registry and Production output check use existing tables; no new schema or migration was introduced. Every box starts in PENDING_QUALITY. Batch registration creates no stock movement and does not increase available stock.
- Quality owns each box's APPROVED / HELD / REJECTED outcome. The WarehouseFinishedBoxQualityPort is the internal command contract; Warehouse updates its own box state and posts one immutable INWARD movement only for an approved box.
- Quality can read the pending/held box queue with quality:read. The Quality-owned Box Quality workflow is connected; the new Quality port is not exposed as a Warehouse self-approval endpoint.
- Sales Order reservations and Dispatch issue remain gated until Sales publishes an authoritative order contract. Dispatch allocation/issue is already connected to the Warehouse finished-box ledger.

## Remaining cross-module contracts

### Quality disposition → Warehouse stock availability
- Quality Inspectors with `quality:read` retain the read-only `GET /api/warehouse/inwards/pending-quality` queue. It exposes the pending Warehouse inward facts without granting Warehouse write access.
- A separate Quality-owned `quality_inward_inspections` record now links the exact Warehouse inward and Purchase goods-receipt line. It records inspector, timestamp, inspection notes, disposition and accepted quantity in the checked unit.
- The Quality API exposes `POST /api/quality/inward-inspections` under the dedicated `quality:inward:inspect` permission. The permission is assigned to ADMIN and QUALITY_INSPECTOR; it does not grant `warehouse:write`.
- This workflow is separate from Job Card reports, special-attention cases, Incoming Kraft Paper and PDI forms. No existing Quality form was repurposed.
- Quality owns the decision record. A Warehouse-owned integration adapter locks and updates the Warehouse inward, and Warehouse remains the only owner of stock movements and balances.
- `ACCEPT` requires a positive accepted quantity no greater than checked quantity. The accepted quantity is converted from the inward checked unit to the item's configured base unit, and only that quantity is posted as an immutable `INWARD` movement with an idempotency key tied to the Quality decision. If accepted quantity is less than checked quantity, the remainder is not made available.
- `HOLD` and `REJECT` require accepted quantity zero. They update the Warehouse inward status to `HELD` or `REJECTED` and do not post stock.
- The Quality inspection insert, Warehouse status update, movement and audit writes share one database transaction. The Warehouse inward is row-locked; a unique Quality inward link and unique movement idempotency key prevent duplicate disposition/posting.
- The Quality inspection migration intentionally stores Warehouse inward and receipt-line identifiers as scalar references rather than cross-module foreign keys. No inspection thresholds or acceptance criteria are invented; inspectors record actual findings and the disposition.
- Flutter Quality Management now exposes a permission-gated inspection form from the Pending inward tab. English/Hindi labels and API/client test cases have been added.

### Production material issue/consumption → Warehouse ledger
- Warehouse can register one or more physical reels against a Purchase-backed inward. Reel weights must reconcile exactly to the inward checked quantity and are stored in the item's base unit using the approved item-unit conversion.
- Quality remains the decision owner. When a reel-tracked inward is ACCEPTED in full, Warehouse posts one immutable, idempotent INWARD movement per reel. An aggregate partial acceptance is rejected for reel-tracked inward until a per-reel Quality disposition workflow exists; no quantity is silently allocated across reels.
- Warehouse exposes per-reel balances and issues a requested portion of a Quality-accepted reel to an existing Production Job Card. The issue is an immutable ISSUE movement linked to the Job Card ID through the read-only ProductionJobCardLookup contract.
- Repeated issue requests with the same idempotency key return the original movement only when all movement details match. Warehouse can reverse an original Job Card reel issue with a linked immutable REVERSAL; balances remain derived from the ledger.
- The recorded workflow is physical issue to the Job Card. FIFO is the default across available reels; a later reel requires a recorded Warehouse override reason. No automatic reservation at Job Card release has been introduced because the older approved records do not specify a release-time reservation rule. Existing active reservations are still deducted from available stock.
- Warehouse owns stock balances and physical issue; Production owns Job Cards and WIP/stage execution. Production can read the issue history but cannot write Warehouse stock movements.
- Controlled BOM requirements are now derived from the immutable Box Specification snapshot. Production calculates planned Raw Material quantity per finished BOX and reconciles net Warehouse issues (ISSUE less REVERSAL). Warehouse rejects non-BOM materials and quantities above the remaining planned requirement; Production Material Ready is blocked until every BOM line is fully issued. Actual per-material consumption/wastage and unused issued material disposition remain unimplemented; net issue is not described as consumption.

### Maintenance spare parts → Warehouse ledger
- Maintenance owns breakdown/repair work and assigned-technician activity. The assigned technician records actual spare-part use while a breakdown is in progress; Warehouse validates the accepted reel balance and posts the immutable ISSUE movement. Warehouse-authorised users can create linked reversals.
- Maintenance reads accepted reel availability and per-breakdown movement history through a Maintenance-facing port. No Maintenance-owned stock balance or spare-parts table is created.
- Master Data now provides the controlled `SPARE_PART` item type, and Maintenance's available-reel selector filters to active Spare Part items. A separate spare-part requirement list remains open; no per-breakdown BOM or quantity plan is invented.

### Sales orders → Production job cards → Dispatch
- The Sales module has Box Specification and Sales Order APIs plus permission-gated English/Hindi Flutter POC screens. It supports customer directory, reusable specifications, immutable versions, controlled Finished Good/BOM mapping, Sales Order create/read/amend/history, Dispatch Requests, delivery confirmation, returns and cancellation workflows.
- The additive V18 migration is committed on `integration/full-erp`. It creates `sales_box_specifications`, append-only `sales_box_specification_versions`, `sales_orders` and append-only `sales_order_versions`. No production/customer records are rewritten.
- Specification attributes are an unseeded JSONB object. No factory dimensions, measurement units, tolerances, pricing or box-specific fields are guessed. A Sales Order currently points to one exact Box Specification version and retains its own revision history.
- Four action-specific Sales order/specification read/write permissions were added and granted to ADMIN only. Sales department role/delegate grants remain open.
- Current Sales API boundary: `/api/sales/box-specifications` supports list/get/create, append-version/history and controlled Production Mapping; `/api/sales/orders` supports list/get/create/amend/history, Dispatch Requests, customer delivery confirmation, customer returns, order closure and cancellation. New orders start in DRAFT. Amendments require a reason, preserve immutable snapshots and use optimistic locking. Cancellation is supported before or after Production starts, with the Production Manager decision when linked Job Cards exist.
- Order creation validates the active customer and matching Paras/Others group, active unit and active specification version. Existing historical references remain usable during amendments when the referenced customer/unit/specification is unchanged.
- The Comprehensive Decision Pack was approved as the working default on 2026-12-14. Adopted rules include: one Sales Order may link to multiple Job Cards; each Job Card belongs to one order; versioned order/specification amendments preserve the production basis and flag affected jobs; one order may have multiple shipment/Dispatch records; Sales creates and assigns the Dispatch request; Warehouse owns allocation; Sales confirms customer delivery separately from Dispatch factory-exit completion.
- Production Job Cards retain the authoritative nullable Sales Order ID and exact Box Specification version ID through the Sales-owned read contract; legacy string references remain as immutable snapshots. Planned Job Card quantity is in BOX; Corrugated WIP balances, stage movements and buffer transfers are in SHEETS. Production locks the Sales Order during Job Card creation and caps cumulative non-cancelled planned boxes at the Sales Order quantity. Sales-owned Dispatch Requests snapshot the order/customer/specification and planned shipment quantity, and Dispatch creates its shipment from that request then records the shipment ID/reference back to Sales in the same transaction.
- Sales Order status transitions beyond the implemented DRAFT/CLOSED/CANCELLED lifecycle, order numbering format, order lines/multiple specifications per order, permitted order-level overrides, commercial rate/value fields and detailed Sales role/delegate grants remain open. Sales Dispatch Request persistence is implemented. Do not invent the remaining rules.
- The migration has not been applied locally or in production. Tests/builds remain deferred.

### Quality clearance and Finished Box Storage → Dispatch
- Quality inspection records and Dispatch's final box/vehicle checkpoints are separate concerns.
- Warehouse now implements the finished-box batch/individual QR registry and a Quality-to-Warehouse disposition port. Pending, held and rejected boxes do not create usable stock; approved boxes post through the immutable Warehouse ledger.
- Quality's per-box APPROVED / HELD / REJECTED workflow is implemented and calls the Warehouse disposition port. Only APPROVED boxes enter the Warehouse stock ledger; HELD/REJECTED boxes remain unavailable.
- Production Job Card output validation is implemented: Warehouse rejects finished-box receipts that exceed recorded Production bundle output (25 boxes per bundle).
- Dispatch allocation, QR loading verification and factory-exit issue are connected to Warehouse reservations/movements. Sales-owned Dispatch Requests now feed Dispatch shipment creation; Sales records customer delivery confirmation separately from factory exit, Admin resolves failed/refused/discrepant deliveries, and Sales Order closure checks full accounted quantity plus resolved returns/discrepancies. Warehouse/Quality customer returns preserve the original dispatched QR and create a fresh QR only after Quality approval.
- Keep Box Quality, Finished Box Storage and Dispatch as distinct workflows.
- Keep Box Quality, Finished Box Storage and Dispatch as distinct workflows.

### Admin/CEO factory-wide overview
- The integrated Admin slice provides audit search and recent activity, not the full approved factory-wide KPI/Action Required/analytics dashboard.
- Department records remain owned by their respective modules. Admin overview should aggregate read-only data under Admin permissions and preserve source-record drill-downs.
- Predictive/strategic analytics remain Admin-only as already approved.

## Verification boundary

- The Quality inward disposition feature is on `feature/quality-inward-disposition`, based on `integration/cross-module-contracts` at `c560b51ff8a47f235683858472ce816244d6eb20`; it has not been merged.
- Backend and Flutter integration tests have been added but remain unrun. The user has deferred tests, builds and CI until credits reload.
- Before merging or deploying, run the consolidated PostgreSQL 19 Flyway/migration and module integration suite, Flutter analyze/tests, Android build and Windows build.
- Validate the full migration stream and all API/permission contracts on a fresh disposable database.
- Do not run migrations on a production database as part of this development step.


## Dispatch ↔ Warehouse ↔ Quality finished-box lifecycle

Implementation branch: `feature/dispatch-warehouse-pdi-lifecycle`.

### Integrated contract

1. **Dispatch shipment** is created from a Sales-owned Dispatch Request snapshot. Dispatch stores the Sales request/order references and returns the created shipment ID/reference to Sales through the Sales-owned adapter.
2. **Warehouse allocation** is Warehouse-owned. Warehouse lists Dispatch shipments in `ASSIGNED` state without an allocation, selects a specific Quality-cleared finished-box batch, and reserves the required number of individual QR boxes. Selection is FIFO within the chosen batch.
3. Allocation uses the existing `warehouse_stock_reservations` ledger. Each box has one reservation with a Dispatch allocation reference and Dispatch shipment source reference. No new stock schema is introduced.
4. **Quality PDI** is read through a Quality-owned lookup port. Dispatch attaches the PDI report, requires complete box and vehicle checklists, and matches the PDI truck number to the assigned vehicle registration when that snapshot is present.
5. Box inspection outcomes map as follows: no defects = pass; minor defects = failed/minor and may be overridden by Admin; critical defects = hard stop. Major defects and failed vehicle checks remain blocked because no approved severity/override mapping exists for them.
6. Dispatch can become `READY_TO_LOAD` only when transport, Delivery Challan, active Warehouse allocation, quantity approval (if partial), and both Quality gates are satisfied.
7. Loading records one QR scan per allocated box. A scan is accepted only when that box is actively reserved for the same Dispatch shipment. Duplicate scans are idempotent.
8. Factory exit posts one immutable Warehouse `ISSUE` movement per box and changes the related reservation to `CONSUMED`. The Dispatch completion, movements, reservation updates, loading event and audit event share one database transaction.
9. Cancellation before loading releases active reservations. In-progress cancellation requires Admin approval and remains blocked once any box has been scanned; the V23 customer-return workflow applies only after customer delivery and does not cover dispatch cancellation/recall.

### API and UI additions

- Warehouse:
  - `GET /api/warehouse/dispatch-allocations/eligible-shipments`
  - `POST /api/warehouse/dispatch-allocations` (requires Dispatch shipment, batch, item and location IDs)
  - `GET /api/warehouse/dispatch-allocations/{dispatchId}`
  - `GET /api/warehouse/dispatch-allocations/{dispatchId}/boxes`
  - Warehouse tab for selecting a batch and allocating its QR boxes.
- Dispatch:
  - Attach Quality PDI and record an Admin minor-failure override.
  - Mark ready, start loading, scan box QR, view allocated QR boxes and complete factory exit.
  - Dispatch Management page is exposed in the main navigation.
- Warehouse finished-box lookup now displays `ALLOCATED` and `DISPATCHED` derived from reservations and immutable stock issues. Available counts exclude allocated and dispatched boxes.

### Remaining integration gates

- **Finished-box Quality disposition is now connected.** Quality owns the `quality_finished_box_inspections` history and the `quality:finished-box:inspect` permission. The Quality UI consumes Warehouse's pending/held QR-box queue and records APPROVED, HELD or REJECTED with findings. The Quality service calls `WarehouseFinishedBoxQualityPort` in the same transaction; Warehouse alone updates box state and posts one stock INWARD movement for APPROVED. HELD remains eligible for re-inspection; APPROVED and REJECTED are final. V17 adds the Quality-owned inspection table. This is source-complete but remains unverified because tests/builds/migrations have not been run.
- Master Data now classifies items as `FINISHED_GOOD` and Warehouse/Dispatch enforce base unit `BOX`. No approved mapping links Sales Box Specification/product references to a particular finished-good item code; Warehouse still requires an operator to select the matching batch and records the product reference for audit.
- Finished-box receipt and Dispatch allocation now explicitly require the selected item's base unit code to be `BOX`; alternate units are not inferred.
- Sales now owns Dispatch Request creation, cancellation, customer delivery confirmation, discrepancy resolution, customer-return reporting and Admin CREDIT/REDELIVER resolution. Dispatch remains the owner of factory-exit and transporter delivery status.
- Dispatch records transporter updates after factory exit. Sales separately records customer-confirmed delivery evidence and only closes an order when all shipment quantities are accounted for and discrepancies/returns are resolved.
- Scanned-box cancellation/recall remains blocked pending a separate Warehouse/Dispatch cancellation-return contract; do not treat a customer-delivery return under V23 as a substitute.

### Verification state

Tests and builds were deliberately not run while the user's CI credit limit is unavailable. Commits use `[skip ci]`; no CI result is claimed. PR #17 is merged into `integration/full-erp` at `2fc8b016b9e49c745208800a1048ace9e8b8090f`. The integration branch is not deployed.


## Production ↔ Warehouse ↔ Quality read-through integration

- Warehouse remains the owner of raw-material issue and stock movement. Its existing reel issue workflow posts an immutable `ISSUE` movement against the Production Job Card, checks available reel balance, applies FIFO by default, and records an override reason when Warehouse selects a later reel.
- Production now consumes a read-only Warehouse port for material issue history. `GET /api/production/job-cards/{id}/material-issues` exposes the Job Card's issue and reversal movements to Production without allowing Production to mutate Warehouse stock.
- Production's `material-ready` confirmation audit now snapshots the number of Warehouse issue and reversal movements observed at confirmation. The current schema has no approved BOM/material requirement list, so this is traceability—not a completeness check of required material quantities.
- The Production Job Card screen now displays Warehouse reel issue/reversal history and Quality reports matched by the existing Job Card number/reference. Quality remains the owner of inspection reports and outcomes; Production's view is read-only.
- Existing Quality report status values (`SUBMITTED` / `FLAGGED`) and per-observation deviations are displayed as recorded. They are not converted into a guessed Job Card-level Quality clearance.
- No new database schema or migration was added for the Production read-through integration. The separate finished-box Quality workflow adds V17.

### Remaining Production integration gates

- Sales has a DRAFT Sales Order API and versioned Box Specification master. New Production Job Cards now store the Sales Order ID and selected Box Specification version ID as nullable scalar references, populated only through the Sales-owned read-only contract. Legacy Job Cards remain unbackfilled.
- No approved BOM/material requirement list exists, so required-versus-issued-versus-consumed material reconciliation cannot be enforced.
- Production now consumes a read-only Quality-owned latest-per-box disposition summary. Final Job Card completion requires all Production-bundled boxes to be registered by Warehouse and every box's latest Quality disposition to be `APPROVED`; stage updates remain available while the Job Card is `IN_PROGRESS`. This is separate from Quality job-level reports and special-attention decisions.
- Production's final Quality clearance gate is implemented in the source-consolidation branch. Stage routing and per-stage input/output/wastage reconciliation remain in Production; actual reel-level consumption/wastage reconciliation remains open because no approved BOM or material-use rule exists.


## Maintenance ↔ Warehouse spare-parts issue integration

- Maintenance owns the breakdown and assigned-technician workflow. Warehouse remains the sole owner of accepted reel availability and stock movements.
- Added `WarehouseMaintenanceSparePartPort` and `WarehouseMaintenanceSparePartAdapter`; Maintenance calls the port and does not import Warehouse repositories.
- The assigned technician can post actual spare-part usage only while the breakdown is `IN_PROGRESS`. Maintenance verifies the authenticated employee matches the assigned technician. A locked breakdown read serializes spare-part posting with machine-test closure.
- Warehouse validates the active item, accepted inward/reel, active location, positive quantity, available reel balance and idempotency key. FIFO is the default; selecting a later reel requires a recorded override reason.
- Warehouse posts one immutable `ISSUE` movement with source system `MAINTENANCE_BREAKDOWN` and source record ID equal to the breakdown ID. The existing movement records the actor, reel, item, location, quantity, reason and timestamp.
- Maintenance exposes available reel balances and per-breakdown movement history through its own permission-scoped APIs. The Maintenance Technician role receives no Warehouse read/write permission.
- Warehouse-authorised users can reverse an original Maintenance spare-part issue through a linked immutable `REVERSAL`; the original movement is retained.
- No new schema or migration was added. No Maintenance-owned stock balance or spare-parts consumption table was introduced.

### Maintenance spare-parts verification boundary and gates

- Java service/adapter tests and a Flutter Maintenance screen widget test were added but not run. No Java build, Flutter analyze/test/build, migration or deployment was run. Commits use `[skip ci]`; no passing CI result is claimed.
- The Maintenance Flutter screen is now linked from the main navigation, but remains POC source and is not physically validated on Windows/Android.
- Master Data classification now includes `SPARE_PART`; Maintenance's available-reel selector filters to active Spare Part items. A spare-part requirement list per machine/breakdown remains undefined.
- Controlled item classification is implemented in this source-consolidation branch. The feature remains unverified and is not production-ready until the deferred consolidated API/Flutter suites and migrations are run.


### Production finished-box output validation details

- Production owns the bundle records and calculates 25 boxes per bundle. The new read-only `ProductionFinishedBoxOutputLookup` uses the Production Job Card repository and bundle history; the Job Card row is locked during Warehouse batch receipt.
- Warehouse checks the Job Card exists, is not cancelled, and has at least one recorded bundle. It sums existing Warehouse batch counts for the canonical Job Card number and rejects a new receipt that would exceed Production's total recorded boxes.
- Warehouse stores the canonical Job Card number as a scalar reference. It does not duplicate Production bundle data or introduce a cross-module foreign key.
- Master Data defines `FINISHED_GOOD` and requires base unit `BOX` at finished-box receipt and Dispatch allocation. Sales now stores the explicit Finished Good item ID in a new immutable Box Specification version through the controlled Production Mapping action. Warehouse derives the item from the Job Card snapshot; operators cannot select an unrelated Finished Good item.
- Java adapter and Warehouse service tests were added but not run. No build, migration or deployment was run; the branch remains unverified.


## Sales Order and Box Specification Flutter POC

- The Sales module now has permission-gated Flutter POC screens for Sales Orders and reusable Box Specifications, in addition to the Paras/Others customer directory.
- Sales Orders support DRAFT creation, list/status filter, quantity/due-date amendments with a mandatory reason, and immutable revision history. Order creation selects an active customer, a latest Box Specification version and an active unit.
- Box Specifications support search, create, flexible JSON attributes, append-version with a reason and immutable version history.
- API models and client methods, English/Hindi labels, API contract tests and screen widget tests were added.
- Sales POC exposes Sales Dispatch Request creation/cancellation, customer delivery confirmation, discrepancy disposition, customer-return workflows and Sales Order cancellation with Production Manager disposition when required. It does not expose unapproved Sales Order confirmation/release.
- New Sales order/specification permissions remain ADMIN-only. Detailed Sales role/delegate grants remain open.
- Tests/builds were not run, no migration was applied, and no Windows/Android device validation or deployment was performed. This remains unverified POC source.


### Sales Order → Production Job Card

**Source checkpoint:** [267c959](https://github.com/mittalshaurya/-factory-management-erp/commit/267c95916e40fb3a7f83c3c34cf7a2e98ab7ce87)

- Added `SalesOrderProductionLookup` as a read-only cross-module contract. The Sales-owned adapter returns the canonical Sales Order, customer, current selected Box Specification version and immutable attribute snapshot, quantity unit, due date and current status.
- Production exposes `GET /api/production/sales-orders` to Job Card managers and accepts only a Sales Order ID plus planned quantity on new Job Card creation. It does not accept client-authored specification snapshots, order numbers or quantity units.
- Production stores `sales_order_id` and `sales_box_specification_version_id` as nullable scalar references in V19. No cross-module foreign keys or duplicate Sales records are created. Existing string references remain intact and null scalar IDs are left unbackfilled.
- One Sales Order can have multiple Job Cards. Each Job Card snapshots the exact specification version selected at creation; later Sales amendments do not mutate existing Job Cards.
- Production now locks the Sales Order row while creating a Job Card and caps cumulative non-cancelled planned finished-box quantity at the Sales Order quantity. Sales amendments are rejected if the new quantity is below already planned linked or legacy Job Cards. Sales Orders with a controlled Finished Good/BOM mapping must use BOX as the order unit.
- Flutter Production POC selects a Sales Order and derives the displayed specification/unit from that record. Tests are added but not run; no migration or deployment was performed.

### Sales Order amendments → Production review

- The approved rule is enforced: any Sales Order amendment after Job Card creation flags all affected Production Job Cards for review; the original production basis is not silently rewritten.
- Sales calls `ProductionSalesOrderChangePort` in the same transaction as the versioned Sales amendment. Production's adapter locks the affected Job Cards, sets the pending revision/review-required flag and records one audit event per affected job.
- Matching uses the authoritative `sales_order_id` when present. Legacy Job Cards with NULL scalar IDs are also matched by normalized exact `sales_order_reference` against the previous/current Sales Order number; no legacy ID or snapshot is backfilled.
- V20 stores revision-at-creation, latest reviewed revision, pending revision, review-required state and review evidence.
- Production's review acknowledgement requires a note, clears the pending flag, and records the reviewed revision/actor/time/note. It does not rewrite the original Job Card quantity or Box Specification snapshot.
- Multiple amendments before acknowledgement move the pending revision forward while retaining each amendment/flag event in audit history.
- Integration tests cover one-order-to-many-job flagging, legacy string-reference matching, snapshot preservation and acknowledgement. Tests/builds were not run.


## Sales customer delivery confirmation and order closure — 2026-12-25

**Original feature branch:** `feature/sales-delivery-confirmation`.  
**Current source candidate:** `integration/full-erp-source-consolidation`, which includes V22 delivery confirmation and V23 customer returns; it is not merged into `integration/full-erp`.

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

**Next gate:** run the backend PostgreSQL/Flyway integration tests and Flutter analyze/widget/build suites when CI capacity is available; no migration or deployment is authorized by this checkpoint.


## Customer return receipt and Quality disposition — V23, 2026-12-25

**Implementation branch:** `feature/sales-delivery-confirmation` (draft PR #18; based on `integration/full-erp`).

- Sales reports a customer return against a specific Sales Dispatch Request and its confirmed Dispatch shipment. The report records requested whole-box quantity, customer findings and optional evidence. Reporting a return after order closure reopens the Sales Order to DRAFT with a new immutable order version; an unresolved return blocks further Dispatch Requests and order closure.
- Warehouse receives original QR box codes only when each code has an immutable Warehouse ISSUE movement for the linked Dispatch shipment. A physical box can be linked to only one customer return. Receipts are recorded per box and remain PENDING_QUALITY until an independent Quality decision.
- Quality inspects returned receipts through its own append-only inspection record. APPROVED, HELD and REJECTED are separate outcomes. Warehouse posts an immutable `RETURN_IN` stock movement only for APPROVED; HELD/REJECTED add no available stock.
- Sales Admin resolves a fully received and Quality-inspected return as CREDIT or REDELIVER. CREDIT accounts the returned quantity commercially. REDELIVER requires every returned box to pass Quality and creates a follow-up Sales Dispatch Request for the returned quantity; the request ID is recorded in a second immutable resolution revision. Both outcomes are audited and append-only.
- The original dispatched finished-box QR and original ISSUE movement are never reactivated or rewritten. Quality-approved `RETURN_IN` increases the Warehouse item/location stock ledger and creates a new available finished-box QR linked to the return receipt; the original QR remains DISPATCHED and is never reactivated. Warehouse creates a fresh, uniquely identified returned-box QR and a return batch only after Quality approval; the original dispatched QR and ISSUE movement remain immutable. The new QR is eligible for ordinary Warehouse allocation and Dispatch.
- Added V23 migration, Sales-owned return lookup, Warehouse receipt/return-stock port and adapter, Quality return-inspection service/API, Sales report/resolution APIs, and English/Hindi POC tabs/dialogs for Sales, Warehouse and Quality. API/integration test source was added.
- Existing role grants were reused; no permissions or role matrix were broadened.
- Tests/builds have not been run because CI usage remains deferred. V23 has not been applied to a local or factory database. No deployment or merge occurred.

**Remaining verification gate:** run Flyway/PostgreSQL integration tests and Flutter analyze/widget tests when CI capacity is available; then validate that a Quality-approved return receives exactly one fresh QR and is eligible for the normal Warehouse allocation path.


## Source-consolidated cross-module gates (2026-12-26)

### Master Data classification → Warehouse / Maintenance / Dispatch

- Admin classifies each item as `RAW_MATERIAL`, `FINISHED_GOOD` or `SPARE_PART`; legacy rows remain unclassified until explicitly classified from approved factory data.
- Production Job Card material issue accepts only `RAW_MATERIAL`; Maintenance spare-part issue and the available-reel selector accept only `SPARE_PART`; finished-box receipt and Dispatch allocation accept only `FINISHED_GOOD` with base unit `BOX`.
- Existing free-text category is preserved and is not used to infer the controlled item type.

### Maintenance breakdown → Production machine availability

- Maintenance owns breakdown and machine-test records. Production's stage write checks a read-only Maintenance lookup for any non-`CLOSED` breakdown on the normalized machine reference.
- Maintenance breakdown reporting and Production stage recording share a transaction-scoped advisory lock keyed by normalized machine reference. A passing machine test closes the breakdown; a failed test leaves it blocking.
- Legacy stage records without a machine reference remain compatible and cannot be checked against Maintenance until a reference is supplied.

### Quality final clearance → Production Job Card completion

- Production updates stage history during execution. Final completion is a separate Production-owned action and requires an `IN_PROGRESS` Job Card, material readiness, at least one recorded Production bundle, exact equality between Production bundled box count and Warehouse registered box count, and latest `APPROVED` Quality disposition for every box.
- Latest Quality disposition is selected by `inspected_at DESC, id DESC`; pending/uninspected, HELD, REJECTED, missing boxes and extra/mismatched output all block final completion.
- Production locks the Job Card during stage recording, bundle recording and final completion. Warehouse takes the same Job Card lock during finished-box receipt and rejects new receipts after final completion.

### Decision-dependent work deliberately left open

- Controlled BOM mapping is implemented in immutable Box Specification versions: one active Finished Good item (base unit BOX) and 1–100 active Raw Material lines with per-finished-box quantities and exact base units. Production validates the mapping against current Master Data, Warehouse issues only BOM materials and caps each issue at remaining planned requirement, and Material Ready requires full issue reconciliation. Automatic material reservation at Job Card release, actual reel-level consumption/wastage capture and unused raw-material disposition remain open.
- Mapping a Sales Box Specification to a controlled Master Data Finished Good is implemented through an explicit authorised Production Mapping action; no SKU is guessed. Existing orders keep their immutable version until Sales explicitly amends them to a newly mapped version.
- Transporter, vehicle and driver master records are required by the approved Dispatch workflow, but their master-data ownership, fields and numbering rules remain undefined. Dispatch currently stores opaque references and immutable shipment snapshots only; no duplicate master tables are created.
- A consolidated read-only Admin/CEO operations dashboard is implemented across Sales, Purchase, Production, Warehouse, Quality, Maintenance, Dispatch and audit aggregates. V27 adds a CEO read-only role; no account is automatically assigned. Financial metrics remain explicitly unavailable until approved price/cost data exists. Additional KPI thresholds and action permissions remain open.
- Sales Order cancellation before or after Production starts uses V25/V26 and an immutable Sales cancellation record. If no Job Card exists, pre-exit Dispatch shipments are cancelled and Warehouse reservations released immediately. If Job Cards exist, Production places them and their WIP on hold pending the Production Manager's STOP_AND_TRANSFER_TO_BUFFER or CONTINUE_AS_BUFFER_STOCK decision. Both outcomes mark eligible WIP/finished output as general buffer stock; Warehouse clears cancellation holds and releases active reservations; Dispatch cancels held pre-exit shipments while preserving loading history. Factory-exited shipments, open customer returns and closed orders still block cancellation. No stock movement is rewritten; raw material already issued is not automatically returned because actual consumption/unused quantity is not reconciled. Cost accounting remains open.
- Detailed Sales role/delegate permissions remain Admin-only until the exact delegated personnel and scopes are approved. The Production Manager cancellation decision and buffer-WIP transfer use a dedicated least-privilege role; no other delegate is inferred.
- The current partial-dispatch approval check is Admin-only. The approved decision also permits explicitly authorised delegates, but the delegate list/role assignment remains undefined and must not be guessed.
- A post-Warehouse-allocation Dispatch quantity-change request/approval workflow is not yet implemented. It must retain Warehouse ownership of the allocation and use the approved Admin/delegate authority once that mapping is defined.

### Verification boundary

- This is a source-consolidation branch assembled from the Sales delivery/returns, Master Data classification, Maintenance machine-availability, Production Quality-completion and subsequent integration work. It is not merged into `integration/full-erp` and no production deployment occurred.
- Tests, builds, Flyway migrations and CI were not run, per the current CI-credit deferral. Source integration must not be described as verified or production-ready.
- V23 Quality-approved customer returns create a fresh QR and a separate return batch linked to the original Job Card for traceability. Production completion and Warehouse original-output reconciliation explicitly exclude these return-created QR boxes/batches, so a return cannot inflate the original Production bundle count or block later completion.


### Finished Good / BOM / Warehouse material integration — 2026-12-26

- Sales owns the immutable Box Specification version and the controlled Production Mapping action. The mapping stores a Finished Good item ID and BOM lines in the existing version attributes; no second product/BOM master is created.
- The Finished Good must be active, classified as FINISHED_GOOD and use BOX. Each BOM line must reference a distinct active RAW_MATERIAL and use its exact Master Data base unit.
- Planned Job Card output is measured in BOX. Corrugated WIP balances, stage records and buffer WIP transfers remain measured in SHEETS; these units are deliberately separate.
- Production locks the Sales Order while creating a Job Card and prevents cumulative non-cancelled planned boxes from exceeding the Sales Order quantity. Sales amendments cannot reduce the order below already planned linked/legacy Job Cards.
- Warehouse material issues are limited to the Job Card's immutable BOM and remaining planned requirement. Production Material Ready requires all BOM lines fully issued without over-issue. Net issued is not actual consumption.
- Warehouse finished-box receipt derives its item from the immutable Job Card specification snapshot; the client cannot choose an unrelated Finished Good item.

### Consolidated Admin / CEO oversight — 2026-12-26

- The read-only operations endpoint aggregates Sales, Purchasing, Production/WIP, Dispatch, Warehouse stock/reservations, Quality dispositions, Maintenance breakdowns and recent audit activity.
- Stock quantities are grouped by item type and base unit; unlike units are never added together. Financial totals are marked unavailable until approved selling-price and costing data exists.
- Proposed V27 adds the CEO role with only dedicated summary, metadata-only activity and operations dashboard read permissions. It excludes Employee and full Audit module access. This role scope remains unapproved; Admin would assign an existing account through the audited role workflow only after approval. No account is automatically reassigned.
- Transporter/vehicle/driver references are visible from shipment snapshots, but a reusable canonical Transport Master registry still requires an ownership/field/numbering decision.

### Dispatch post-allocation quantity approval — 2026-12-26

- An Admin may change an allocated shipment's planned whole-box quantity only while it is ASSIGNED and before final box PDI, Delivery Challan, READY_TO_LOAD/loading/factory exit.
- The existing Warehouse reservation set is released in full, then Warehouse creates a replacement allocation from the same batch/item/location for the revised quantity. Dispatch cannot directly edit Warehouse reservations.
- Approval evidence binds Admin account, reason, approved quantity and shipment reference; the operation is audited. The Sales-owned Dispatch Request planned quantity is updated in the same transaction. A failed reallocation rolls back the Dispatch quantity change, Sales request update and prior Warehouse reservation release.
- The existing `dispatch:approve` permission is currently Admin-only. Delegated approval remains a proposal until named personnel and scopes are confirmed.

### Master Data → Maintenance → Production machine registry — 2026-12-26

- Master Data owns machine identity, machine code, specifications, activation and permanent opaque QR payload. Machine code and QR payload are immutable; Admin deactivates instead of deleting.
- Maintenance consumes MachineRegistryLookup through a read-only port. It owns breakdown/repair, preventive schedules and immutable inspection outcomes. New breakdown rows may carry machine_id; legacy machine_reference remains and is not backfilled.
- Maintenance QR lookup returns master fields plus bounded maintenance history, schedules and inspections. Warehouse spare-part usage is read from Warehouse's existing port; no stock is duplicated.
- Production obtains active machine options using production:read and can submit machineId for stage runs/WIP issue; controller resolves it to the immutable machine code before invoking ProductionService. Legacy text references remain accepted.
- Maintenance's availability adapter serializes on the normalized machine code and blocks Production stage recording/WIP issue for inactive registered machines, an open breakdown, or a schedule whose latest inspection is FAIL. A later PASS for that same schedule clears only that inspection hold.
- Maintenance report/inspection and Master Data machine create/deactivation use the same per-machine advisory lock as Production availability checks, preventing races around machine activation and inspection outcomes.
- New permission maintenance:schedule:manage is granted only to ADMIN. Existing maintenance:read/maintenance:work and master permissions remain unchanged.
- Admin/CEO operations dashboard receives Maintenance-owned aggregates through `MaintenanceOperationsDashboardLookup`: active machines, active/due/overdue schedules, unresolved failed inspections and inspection outcomes over the last 30 days. It does not expose Maintenance records or duplicate their ownership.
- V28 is additive, leaves machine_id nullable, and performs no guessed backfill. It is not applied to any database. Binary photo/document storage remains open pending a safe backup/synchronisation choice.


### Production material consumption, wastage and unused return — V31
- Production records one immutable reconciliation per original active Warehouse material ISSUE: actual consumed quantity, production wastage and unused balance. All three quantities must exactly equal the issued quantity.
- Production cannot reconcile an issue that belongs to another Job Card, has already been reversed, or has already been reconciled. Duplicate identical submissions return the original reconciliation; conflicting changes are rejected.
- The unused balance is returned to the same original reel and source location by a Warehouse-owned immutable INWARD movement, with its own idempotency key and audit event. Production cannot edit stock balances or post Warehouse movements directly.
- Job Card final completion is blocked until every active Warehouse material ISSUE has an immutable consumption/wastage/unused-return reconciliation. Fully reversed issues are excluded.
- V31 adds production_material_consumptions, an append-only table, a dedicated production:material:consume permission for ADMIN and PRODUCTION_MANAGER, and registers the new table for factory-to-Gurgaon replication. V31 is source-only until a separately authorised database migration.


### Dispatch cancellation after QR scanning — Admin-confirmed physical return
- An in-progress shipment can be cancelled only by Admin with a reason. If boxes were scanned, the cancellation request must include the exact unique set of scanned QR codes physically returned to Warehouse; missing, extra, duplicate or foreign-allocation codes are rejected.
- Warehouse validates that every returned QR belongs to the shipment's current allocation. The existing Warehouse allocation-release transaction then releases the reservation set; no factory-exit ISSUE movement is created because factory exit has not occurred. The scan history remains immutable and the cancellation approval snapshots the returned QR list.


### Dispatch delegated approvals — DISPATCH_APPROVER role (V32)
- Added a dedicated DISPATCH_APPROVER role with dispatch:read, dispatch:write and dispatch:approve. No account is assigned automatically; Admin must assign an existing authorised employee through the audited account-role workflow.
- The role may approve partial Dispatch creation and post-Warehouse-allocation quantity changes. Quality overrides and in-progress shipment cancellation remain Admin-only.
- Approval evidence stores the actual approver role and account. The role is additive and does not grant Employee, Audit or unrelated module permissions.
