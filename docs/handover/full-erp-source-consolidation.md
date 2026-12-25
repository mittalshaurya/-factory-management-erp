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

- Material BOM/specification-to-raw-material requirements and actual reel-level consumption/wastage reconciliation are not defined; Warehouse issue history is traceable, but no required-versus-consumed calculation is invented.
- Sales Box Specification/product reference to a specific finished-good item code remains undefined. Classification validates item type/base unit but does not infer SKU mapping.
- Transporter, vehicle and driver master records are required by the approved Dispatch workflow, but their master-data ownership, fields and numbering rules remain undefined. Dispatch currently stores opaque references and immutable shipment snapshots only; no duplicate master tables are created.
- CEO KPI definitions, thresholds, refresh behaviour, detail visibility and action permissions remain open. Existing Admin audit/activity is not the complete CEO dashboard.
- Sales Order cancellation after Production starts is an approved controlled-status-change requirement but has no end-to-end command yet. WIP, finished boxes, reserved stock and related costs must remain traceable; the exact disposition/hold rules and cross-module cancellation behaviour need specification before implementation.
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
