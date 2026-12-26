# Full ERP source consolidation — handover

**Repository:** `mittalshaurya/-factory-management-erp`  
**Candidate branch:** `integration/full-erp-source-consolidation`  
**Base:** `feature/sales-delivery-confirmation` (which is based on `integration/full-erp`)  
**Status:** source-consolidation candidate; not merged, tested or deployed.

## Consolidated source slices

- Existing `integration/full-erp` module foundations and integrations: Employee/Admin, Master Data, Purchase, Warehouse, Production, Quality, Maintenance, Sales, Dispatch and consolidated Flutter POC.
- Sales V21–V23: Sales-owned Dispatch Requests; Dispatch shipment handoff; separate factory-exit/customer-delivery confirmation; Admin discrepancy disposition; customer returns through Warehouse receipt and independent Quality disposition; fresh QR for Quality-approved returns.
- Master Data V24: controlled `RAW_MATERIAL`, `FINISHED_GOOD`, `SPARE_PART` classification. Warehouse material issue, Maintenance spare-part issue/selector, finished-box receipt and Dispatch allocation enforce the matching item type; finished goods require base unit `BOX`. Legacy rows remain unclassified until Admin classifies them from approved factory data.
- Maintenance → Production: open breakdowns block machine-referenced Production stages. Maintenance and Production use the same transaction-scoped advisory lock on normalized machine reference.
- Production → Quality → Warehouse: stage and bundle progress continues while the Job Card is `IN_PROGRESS`; final completion requires full Warehouse registration of all Production-bundled boxes and latest `APPROVED` Quality disposition for every box. Job Card row locking serializes stage, bundle, receipt and completion actions.
- Flutter API client/models/localization/screens combine Sales delivery/returns, item classification and final Job Card completion actions.

## Sales Order cancellation hold — V25

- POST /api/sales/orders/{id}/cancel is available to the existing Sales Order write authority and requires a reason. It applies whether or not Production has started. Sales cancellation immediately blocks further Production activity pending the Production Manager's explicit stop-or-continue-as-buffer-stock decision.
- The Sales-owned sales_order_cancellations row is immutable and snapshots affected Job Cards, WIP, finished boxes, reservations and Dispatch shipments. Each module stores only a scalar cancellation reference and audits its own hold.
- Production does not automatically cancel any linked Job Card. All linked jobs and WIP are temporarily held while the Production Manager chooses STOP_AND_TRANSFER_TO_BUFFER or CONTINUE_AS_BUFFER_STOCK. The chosen disposition must preserve the original Sales Order link for traceability while ensuring all resulting goods are general buffer stock, not allocated to the cancelled order.
- Warehouse holds all finished-box QR identities linked to the affected Job Cards and active Dispatch reservations. Finished boxes without an existing active Dispatch reservation receive a hold reservation so aggregate available stock is reduced without fabricating or mutating a stock movement.
- Dispatch retains each shipment's existing state/loading evidence and blocks all further shipment writes while the cancellation reference is present. Factory-exited shipments are a hard stop and must be resolved through the customer delivery/return workflow first.
- The Sales Order and active Dispatch Requests become CANCELLED. Open customer returns, closed/already-cancelled orders and factory-exited Dispatch shipments block the command. If there are no linked Job Cards, pre-exit Dispatch shipments are cancelled and Warehouse reservations released immediately; otherwise the Production Manager must decide stop or continue as buffer stock.
- V26 now adds the Production Manager decision endpoint and module-owned resolution operations. STOP_AND_TRANSFER_TO_BUFFER cancels non-completed Job Cards; CONTINUE_AS_BUFFER_STOCK preserves their prior status. Both mark Job Cards/WIP as buffer stock, clear Production/Warehouse holds, release active Warehouse reservations, and cancel held Dispatch shipments while preserving loading history. The Production Manager role/permission is created but no employee account is assigned to it by this migration. Raw-material issue reconciliation and operational reuse of buffer WIP across future Job Cards still need completion; no raw-material quantity is automatically returned. No database migration was applied and no deployment occurred.
## Ownership preserved

- Sales owns customers, Sales Orders, Box Specification versions, Dispatch Requests, customer delivery evidence, discrepancy/return reporting and commercial return resolution.
- Dispatch owns shipments, transport, PDI checkpoints, loading and factory exit.
- Warehouse owns inward, stock balances, finished-box identity, reservations, movements and returned-box receipt.
- Quality owns inspection history and disposition decisions.
- Production owns Job Cards, stage/bundle execution and final Job Card status.
- Maintenance owns breakdowns, repair assignments and machine-test outcomes.
- Master Data owns controlled item classification; Admin remains the classification authority.
- Admin audit/oversight remains read-only across module-owned records except for separately authorised actions.

## Remaining integration gates

- Controlled Box Specification Finished Good/BOM mapping and Warehouse issue enforcement are implemented. Automatic material reservation at Job Card release, actual reel-level consumption/wastage capture and unused raw-material disposition remain open.
- Sales Box Specification to Finished Good item mapping is implemented through an explicit authorised Production Mapping action; Warehouse derives the item from the immutable Job Card snapshot. No SKU mapping is inferred.
- Transporter, vehicle and driver master records are required by the approved Dispatch workflow, but their master-data ownership, fields and numbering rules remain undefined. Dispatch currently stores opaque references and immutable shipment snapshots only; no duplicate master tables are created.
- A consolidated read-only Admin/CEO operations dashboard is implemented across Sales, Purchase, Production, Warehouse, Quality, Maintenance, Dispatch and audit aggregates. V27 proposes a dedicated read-only CEO role; the exact access scope remains pending user approval and no account is automatically assigned. Financial totals remain unavailable until approved price/cost data exists.
- Sales Order cancellation has a source-level vertical slice (V25/V26): immutable Sales cancellation evidence, Production Job Card/WIP holds, Warehouse finished-box QR and reservation holds, Dispatch shipment execution holds, and Production Manager stop-or-buffer disposition. It applies before and after Production starts; no-Job-Card cancellations resolve pre-exit Dispatch and Warehouse reservations immediately. Factory-exited shipments and unresolved customer returns block cancellation. Raw-material consumption/unused-material disposition and cost accounting remain open.
- Partial dispatch currently enforces Admin approval only. The approved workflow also allows explicitly authorised delegates, but the delegate list/role assignment is undefined.
- Post-Warehouse-allocation Dispatch quantity-change request/approval is not implemented; it must preserve Warehouse allocation ownership and use the approved Admin/delegate authority.
- Detailed Sales role/delegate grants remain Admin-only pending the role matrix.

- Dispatch cancellation/recall after one or more boxes have been scanned remains blocked. The V23 customer-delivery return workflow is not a substitute for a Warehouse/Dispatch return-to-stock contract for an in-progress cancelled shipment.
- Maintenance machine master/QR registration and shared photo/document attachments are not implemented. The initial-version requirement is recorded, but machine identity fields, attachment schema/storage, retention and module permissions need an approved design before new tables or storage are added.

## Verification and safety boundary

- No tests, builds, CI workflows or Flyway migrations were run for this combined branch under the current CI-credit deferral.
- No local/factory database migration or production deployment occurred.
- Original feature branches and draft PRs #18 and #19 remain unchanged/open. This branch does not merge them into `integration/full-erp`.
- Do not treat this source candidate as verified or production-ready. Once CI capacity is available, run the consolidated PostgreSQL/Flyway backend suite, Flutter analysis/tests and Windows/Android builds before any merge or deployment.
- Returned replacement QR boxes are excluded from the original Production Job Card's bundled-output count. Customer-return batches retain the original Job Card reference for traceability but are not counted as new Production output.

## Latest source checkpoint — Sales Order cancellation hold (2026-12-26)

- Latest candidate head: `95173ce6bcf7da7469511aac9f5b69851769cd99` on `integration/full-erp-source-consolidation`.
- Candidate is 286 commits ahead and 0 behind `integration/full-erp`. V22–V25 are present on the candidate; no migration has been applied to a database.
- Cancellation now matches both Sales-owned Dispatch Request shipment IDs and legacy Dispatch shipments by the full historical Sales Order number list. Legacy Production Job Cards are likewise matched against prior Sales Order number snapshots; this avoids leaving pre-linkage records outside the hold.
- Warehouse creates hold reservations only for approved, stock-backed AVAILABLE finished boxes that do not already have an active Dispatch reservation. Pending/HELD/REJECTED boxes are held by identity but do not create phantom reserved quantity.
- The latest head has no push-triggered workflow runs. No tests, builds or CI were started. PR #18 and PR #19 remain open/draft/unmerged. No merge or deployment occurred.
- Source is not verified or production-ready. The next required approval gate is Admin final disposition/release mapping (including evidence, cost treatment and permitted outcomes); pre-production cancellation policy also remains undefined. Other existing gates remain BOM/material consumption, SKU mapping, transport master-data, delegate permissions/post-allocation quantity changes, CEO KPIs, scanned-box recall/return-to-stock and Maintenance QR/document storage.

## V26 — Production Manager stop-or-buffer decision

- Added `PRODUCTION_MANAGER` role and the dedicated `production:sales-order-cancellation:decide` permission. The migration does not assign any account to the role; Admin must assign the correct existing employee account through the established account workflow.
- Added immutable `sales_order_cancellation_production_decisions` evidence.
- Production Manager can choose `STOP_AND_TRANSFER_TO_BUFFER` or `CONTINUE_AS_BUFFER_STOCK`. Both outcomes mark linked Job Cards and WIP balances as buffer stock and clear the temporary Production hold. STOP cancels non-completed Job Cards; CONTINUE preserves their prior status.
- Warehouse clears cancellation holds from finished-box identities and releases active reservations, so eligible Quality-approved finished boxes return to general availability. Pending/held/rejected Quality boxes remain blocked by their Quality status.
- Dispatch cancels the held shipments, clears their temporary cancellation hold and preserves existing loading/scan history. Factory-exited shipments remain a hard stop before Sales cancellation.
- Flutter Production POC exposes the two-choice decision to accounts with the dedicated permission. Sales POC explains the pending Production Manager decision.
- Remaining material-flow gap: raw materials already issued to Production are not automatically returned, because actual consumption/unused quantities are not yet reconciled. Buffer WIP is marked and traceable; cross-Job-Card transfer is implemented through paired immutable ADJUSTMENT movements with a dedicated Production Manager permission. No automatic material return is fabricated.
- Verification: tests/builds/CI not run; V25/V26 not applied to a database; no deployment or merge.

## Latest checkpoint — Production Manager decision and account assignment (2026-12-26)

- Candidate head: `26f1b23cd698ae43d4004c9010fe1c420d8d21b6`; 340 commits ahead and 0 behind `integration/full-erp`.
- V26 adds the Production Manager role with Production read access and the dedicated cancellation decision permission. Admin can assign an existing employee account to the role through a new audited role-change action; changing a role invalidates existing sessions.
- Production POC exposes the stop-or-buffer decision. Decision is stored in a separate immutable Sales cancellation decision table. STOP cancels non-completed Job Cards; CONTINUE preserves their status. Both mark Production WIP/Job Cards as buffer stock.
- Warehouse releases active cancellation reservations and clears temporary finished-box holds; Quality states still gate availability. Dispatch cancels held shipments and preserves their loading history.
- Raw-material issue reconciliation and reuse of buffer WIP across Job Cards remain incomplete. No automatic raw-material return is posted.
- No tests/builds/CI run; latest push-triggered workflow list empty. V25/V26 not applied to any database. No PR merged or deployment made.

## 2026-12-26 — Backend development checkpoint

- Sales Order cancellation: corrected insert parameter ordering; cancellation before/after Production start is supported; when no Job Card exists, pre-exit Dispatch shipments are cancelled and Warehouse reservations released without an unnecessary Production Manager decision.
- Production cancellation: Production Manager stop/continue decisions remain the source of Job Card disposition; both paths mark eligible WIP/finished output as general buffer stock. The new dedicated role has read, cancellation-decision and buffer-WIP-transfer permissions. Admin assigns the existing employee account.
- Product and material planning: immutable Box Specification versions now hold a controlled Finished Good item mapping and BOM. Job Card creation, Warehouse material issues, material readiness and finished-box receipt all consume that mapping. Planned Job Card quantity is in BOX while Corrugated WIP and stage movements remain in SHEETS; the two quantities are not conflated. Production also locks the Sales Order during Job Card creation and prevents cumulative non-cancelled Job Cards from exceeding its quantity.
- Buffer WIP: added explicit paired-movement transfer between Job Cards, with a dedicated permission and UI action.
- CEO dashboard: added read-only consolidated aggregates across Sales, Purchase, Production, Warehouse, Quality, Maintenance and Dispatch, with stock totals grouped by base unit.
- Latest additions do not change the selected database engine or deploy/apply migrations. Tests, builds and CI have not been run per current instruction.
- Remaining development gates requiring new schema or additional business approval: actual per-material consumption and unused issued material disposition; Master Data machine registry/permanent machine QR plus machine specifications/documents/schedules; exact delegate personnel and permitted approval scopes; Sales Order amendment handling when an already-created Job Card's specification/quantity changes; finance data model/pricing/costing rules. Transporter/vehicle/driver entries currently appear on the dashboard as shipment-linked snapshots, not a reusable master registry.


## Current source branch checkpoint — 2026-12-26

- Branch head: `e74e07e6b1bc18cd2875984d7201465b7b404b14`; 659 commits ahead and 0 behind `integration/full-erp`. No push-triggered workflow runs are present. No tests/builds/CI have been run.
- Added Admin-approved post-allocation Dispatch quantity change while ASSIGNED and before final box PDI, Delivery Challan, READY_TO_LOAD, loading or factory exit. Dispatch locks Sales Order/Dispatch Request/Shipment in ownership order, updates the Sales-owned Dispatch Request quantity, releases the full previous Warehouse reservation set, and reallocates the revised whole-box quantity from the same batch/item/location in one transaction. A failed reallocation rolls back all three modules.
- Direct Dispatch cancellation now obtains the Sales Order/Dispatch Request lock before the Dispatch shipment and Warehouse locks, and updates the Sales-owned request through its port. This keeps cancellation and quantity-change lock ordering consistent with Sales ownership.
- Buffer Corrugated WIP transfer is restricted to Job Cards using the same immutable Box Specification version and exact SHEETS unit; quantity precision is capped at the WIP ledger's three decimal places.
- Production finished output remains planned in BOX while Corrugated WIP/stage/transfer quantities remain in SHEETS. BOM plan separately shows planned raw materials, net Warehouse issue and remaining-to-issue.
- The proposed CEO role has only dedicated dashboard summary, metadata-only activity and operations permissions; it intentionally does not grant Employee or full Audit module access. This role scope remains pending explicit approval. No account is assigned.
- PR #18 (Sales delivery/returns) and PR #19 (Master Data item classification) remain separate open draft PRs; neither is merged. The source consolidation branch has not been opened as a PR.
- No V25–V27 migration has been applied to any database. No merge or deployment occurred.
- Remaining approval/schema gates: actual raw-material consumption and unused-material disposition; Master Data machine registry/permanent QR/documents/preventive schedules; named delegated approvers and scopes; whether existing Job Cards may adopt amended Sales specification/quantity or must retain their immutable snapshot; canonical Transport Master registry; and approved finance/pricing/costing model.

## Machine Registry source increment — 2026-12-26

- Added V28 Master Data machine identity/QR and Maintenance preventive schedule/inspection schema. Master Data exposes Admin-only create/update/deactivate; machine code and random QR payload are permanent and immutable.
- Added read-only MachineRegistryLookup integration for Maintenance and Production. Maintenance QR resolves master fields, breakdown/repair history, preventive schedules and inspections; Warehouse spare-part movement history remains Warehouse-owned.
- New breakdowns may link machine_id; legacy text-only references remain supported and are not backfilled. Registered inactive machines cannot be bypassed using a legacy text reference.
- Admin-only maintenance:schedule:manage controls schedule setup. Maintenance users with maintenance:work record immutable PASS/FAIL inspections. PASS advances due date; unresolved FAIL and inactive machine states block Production stage runs and WIP issues.
- Production can list active machines and submit machineId for stage runs/WIP issues; the controller resolves the immutable code before invoking existing Production service logic.
- Master Data and Maintenance UIs display/print permanent QR labels, scan on Android and accept USB keyboard-wedge QR input on Windows. Machine history displays Warehouse-sourced spare-part usage. The consolidated Admin/CEO dashboard now shows active machines, active/due/overdue preventive schedules, unresolved failed inspections and recent inspection outcomes through a Maintenance-owned read-only port.
- Binary photo/document upload is not yet implemented because no storage subsystem exists; choose DB binary storage versus local file storage with backup/off-site sync in mind.
- Tests have been added/updated but not run. V28 has not been applied. No merge, deployment or PR creation occurred.


## V31 — Production material consumption and unused-stock reconciliation (2026-12-26)

- Added an immutable Production reconciliation for each active Warehouse material issue, separating consumed quantity, wastage quantity and unused quantity. The three quantities must reconcile exactly to the original issue.
- Warehouse alone posts unused quantity back to the same original reel/location as an immutable INWARD movement. Return movements use a stable idempotency key and produce a Warehouse audit event; Production stores the linked Warehouse movement ID.
- Job Card completion now checks that every active material issue is reconciled. Reversed issues are excluded; cancellation holds, Sales amendment review and non-IN_PROGRESS states block new reconciliation.
- Added a dedicated permission for ADMIN and PRODUCTION_MANAGER, API record/list endpoints, an append-only V31 table and replication registration for Gurgaon.
- No migration applied; tests/builds/CI remain deferred; no merge or deployment occurred.


## Dispatch scanned-box return before factory exit (2026-12-26)

- In-progress LOADING cancellation now requires Admin approval/reason and an exact unique list of scanned QR boxes physically returned to Warehouse.
- Dispatch compares the submitted QR set with its immutable scan events and validates every code against the shipment's Warehouse allocation before releasing the allocation.
- Warehouse releases reservations through its existing owner port; no stock movement is posted because factory exit has not occurred. Scan history and approval evidence are retained.
- Source-only change; tests/builds/CI not run; no migration or deployment occurred.


## V32 — Dispatch delegated approval role (2026-12-26)

- Added DISPATCH_APPROVER with only Dispatch read/write/approve permissions; no employee account is automatically assigned.
- Partial Dispatch approval and post-allocation quantity changes now accept ADMIN or DISPATCH_APPROVER. Evidence captures the actual role and approver account.
- Quality overrides and scanned/in-progress cancellation remain Admin-only. Admin must assign the role only to authorised existing employee accounts.
- Source-only migration V32; no tests/builds/CI, migration application, merge or deployment occurred.
