# Factory ERP — production Flutter client

**Status:** Frontend page implementation in progress on a separate feature branch. Backend integration and runtime verification are intentionally deferred.

## Scope and boundaries

- Installed Flutter client target for Windows and Android.
- The client will communicate only with the secured Spring Boot REST API; it will never connect directly to PostgreSQL.
- Department workspaces remain distinct: Sales, Purchases, Warehouse, Production, Quality, Maintenance and Dispatch. Finished Box Storage remains within its approved Warehouse/Quality workflow boundaries and is not collapsed into Dispatch.
- English/Hindi support, individual accounts and server-enforced least-privilege permissions remain requirements for the full client.
- Existing `poc/flutter-client/` remains untouched. This app is a separate implementation, not a promotion or copy of the disposable POC.
- Backend source and API contracts are not assumed to be tested or operational. The interface must show unverified, loading, empty and failure states honestly. A screen or local interaction must not imply that a server-side transaction succeeded unless the API confirms it.

## Implemented frontend surfaces

- Responsive dark workspace shell for desktop and narrow layouts, with an English/Hindi language selector that updates visible text without changing stored ERP data.
- Department workspace navigation, a My Operations overview with assigned-work/pending-action/recent-activity panels, and department overview cards.
- Layered department navigation for Sales, Purchases, Warehouse, Production, Quality, Maintenance, Dispatch, Employees & Users and Management Insights. Each has a department overview and distinct sub-pages/registers rather than one all-in-one screen.
- Distinct page layouts for every listed module area, with contextual register columns, expandable page-detail sections, local search/status filter controls, page-specific draft forms and a review-preview step. These are frontend-only interactions: no record is persisted and no transaction is submitted until backend integration is implemented. Draft fields are mapped to the inspected API contracts where available; they remain local previews and do not establish server-side validation or transaction success.
- A sign-in entry dialog with disabled credential fields and an unavailable authentication state; no credentials are submitted or stored.
- A typed `ErpAccountSummary` parser for the documented `GET /api/auth/me` response (`accountId`, `employeeId`, `username`, `role`, `permissions`, `passwordChangeRequired`). When a validated summary is supplied to the app, workspace cards, department pages and local draft controls are filtered by the returned permission codes rather than hard-coded role names. A mandatory password change locks department access. The server remains authoritative for every API request.
- Bilingual English/Hindi plain-text UI, translated department/page navigation, common status messages, form labels, search hints, tooltips and draft actions. Unknown server-supplied or future labels safely fall back to their original text until translated.
- Production pages for Overview, Job Cards, a selectable four-stage board (Corrugation, Printing, Slotting and Gluing) with stage-run draft review, a dedicated corrugated buffer WIP ledger and transfer draft, a separate Production Rework register with pass filters and API-aligned fields, and a date-filtered daily Production Output report with stage-level input, output and wastage breakdown.
- Sales pages for Overview, a separate Customers register, versioned Box Specifications, Production Mappings, dedicated API-aligned Customer Orders and a separate Dispatch Requests assignment/cancellation workspace, dedicated API-aligned Customer Delivery Confirmations with outcome/quantity/evidence review, a separate Admin-only Delivery Discrepancy Resolutions page, Customer Returns and dedicated Admin-gated Customer Return Resolutions with Warehouse receipt and Quality completion prerequisites, preserving Sales, Production, Warehouse and Dispatch ownership boundaries.
- Purchases pages for Overview, a dedicated Suppliers master workspace, a dedicated Purchase Orders workspace with repeatable API-aligned line drafts, and a dedicated Goods Receipts workspace with repeatable purchase-order-line receipt drafts. Supplier, purchase-order and receipt draft fields now follow the API contract, including explicit line references and quantities; these remain local previews and do not create purchasing or Warehouse transactions.
- Warehouse pages for Overview, Stock Overview, a dedicated filterable Stock Ledger, separate Inward and Issue entry layouts with local draft/review previews, Transfers, Reservations, Finished Box Storage with a dedicated batch-receipt and individual box-lookup screen, Finished Box Allocation and Customer Return Receipts as distinct workflows.
- Quality pages for Overview, separate API-aligned Inward Inspections, Finished Box Inspections and Customer Return Inspections with their own submission fields and disposition options, a dedicated Inspection Reports workspace with draft review, Findings, Dispositions and Special Attention; no universal checklist or numerical tolerance is invented.
- Maintenance pages for Overview, a dedicated API-aligned Breakdown reporting workflow, separate Repair Jobs and Parts Usage workspaces, and a dedicated Operational Tests review workspace registers, Operational Tests, a dedicated Preventive Schedules workspace with machine, interval, next-due-date and active-state draft review, and separate Preventive Inspections.
- Dispatch pages for Overview, Shipment Queue, Pre-dispatch Inspection, separate Loading Manifest and Challan Register workspaces with independent local draft/review layouts, Transport Updates with typed transporter event drafts, discrepancy/evidence fields and separate customer-delivery confirmation, Transport Masters for transporter/vehicle/driver records, and Delivery Confirmation, explicitly distinct from Warehouse stock allocation.
- Management Insights pages with date-scoped report layouts, metric placeholders, trend/breakdown areas and detail tables.
- Employee pages for Overview, Employee Register, User Accounts, a dedicated monthly Attendance register, and separate Employee QR Codes and Employee Documents workspaces.
- Reusable integration-status panel and a narrow-screen Modules sheet so all departments remain reachable on phones.
- Explicit “Backend connection not verified” status and module placeholder state.
- Minimal Flutter-only dependency manifest; no production API, persistence, scanner or printing package has been selected or added yet.

## Verification status

- Automated widget tests are present in `test/app_shell_test.dart`, covering the department shell, English/Hindi switching and form labels, permission-filtered workspace/page visibility, write-gated draft controls, forced password-change locking, repeatable lines, Warehouse inward/issue review previews, and the separation of warehouse and production sub-pages.
- Tests and Windows/Android builds have **not** been run. The current container has no Flutter/Dart SDK. Recent GitHub Actions attempts have failed before exposing executable step results or usable job logs; no analyzer, test or build success is claimed. Testing is intentionally deferred until the project's final verification phase.
- The permission-aware UI consumes a validated account summary but the sign-in/session adapter is not connected yet. Cookie persistence, CSRF handling, `/api/auth/login`, forced `/api/auth/change-password`, `/api/auth/logout` and session-expiry handling remain integration work.
- Backend transactions, offline behaviour, QR scanning, printing, encrypted local storage and physical-device behaviour remain unverified.
- The existing POC hardware verification items remain release gates; creating this separate frontend workspace does not mark those gates as passed.
- Do not merge, deploy, connect to production endpoints or apply database migrations as part of this scaffold.

## Next implementation slices

1. Bilingual shell, translated common form labels and permission-aware presentation are implemented. Review domain-specific Hindi terminology with factory users before treating it as approved terminology.
2. Define a typed API boundary from the documented contracts, with explicit timeout, malformed-response, unauthorised and unavailable states.
3. Department pages, local draft previews and responsive layouts are implemented as frontend-only surfaces. Sales Customers, Box Specifications, Production Mappings and customer delivery/return workflows; Maintenance Repair Jobs, Parts Usage and preventive maintenance; Quality inspection types; Dispatch loading/challan; and Warehouse finished-box storage/allocation/returns are separately navigable. Production Output has a date-filtered stage breakdown. Purchase supplier/order/receipt fields have been aligned to their controller contracts. Sales Customers, Maintenance Repair Jobs/Parts Usage/Preventive Schedules, and Dispatch Loading Manifest/Challan Register are separate sub-pages; Production WIP and Output and Warehouse Inward and Issue remain separate as well. A validated `/api/auth/me` account summary now drives workspace and subpage visibility, and local draft controls require matching write/work permissions. This is presentation filtering only; server-side authorization, authenticated API calls, record detail, validation and workflow submissions remain mandatory integration work.
4. Add contract/widget tests and verify Windows and Android builds when a Flutter SDK/CI runner is available.
