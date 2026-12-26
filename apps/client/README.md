# Factory ERP — production Flutter client

**Status:** Production client workspace scaffold created on a separate feature branch. This is frontend source only; backend integration and runtime verification are not complete.

## Scope and boundaries

- Installed Flutter client target for Windows and Android.
- The client will communicate only with the secured Spring Boot REST API; it will never connect directly to PostgreSQL.
- Department workspaces remain distinct: Sales, Purchases, Warehouse, Production, Quality, Maintenance and Dispatch. Finished Box Storage remains within its approved Warehouse/Quality workflow boundaries and is not collapsed into Dispatch.
- English/Hindi support, individual accounts and server-enforced least-privilege permissions remain requirements for the full client.
- Existing `poc/flutter-client/` remains untouched. This app is a separate implementation, not a promotion or copy of the disposable POC.
- Backend source and API contracts are not assumed to be tested or operational. The interface must show unverified, loading, empty and failure states honestly. A screen or local interaction must not imply that a server-side transaction succeeded unless the API confirms it.

## Current scaffold

- Responsive dark workspace shell for desktop and narrow layouts.
- Department workspace navigation and overview cards.
- Initial Production Workbench UI with local stage selection for Corrugation, Printing & Slotting, Pasting & Gluing and Rework; the screen explicitly shows that no job-card data is available before backend verification.
- Initial Sales Workbench UI separating Customer Orders from Dispatch Requests and explicitly preserving Sales, Warehouse and Dispatch ownership boundaries.
- Initial Purchases Workbench UI separating Purchase Orders from Goods Receipts while preserving Warehouse ownership of stock balances and movements.
- Initial Warehouse Workbench UI for Stock Overview, Stock Movements, Reservations and Finished Box Allocation, with all data and write actions withheld pending backend verification.
- Initial Quality Workbench UI separating Inspection Reports from Findings & Dispositions; it does not invent universal checklists or numerical tolerances.
- Initial Maintenance Workbench UI for Breakdowns, Repairs & Parts and Operational Tests.
- Initial Dispatch Workbench UI for Shipments, Loading & Challan and Delivery Confirmation, explicitly distinct from Warehouse stock allocation.
- Reusable integration-status panel and a narrow-screen Modules sheet so all departments remain reachable on phones.
- Explicit “Backend connection not verified” status and module placeholder state.
- Minimal Flutter-only dependency manifest; no production API, persistence, scanner or printing package has been selected or added yet.

## Verification status

- Automated widget tests are present in `test/app_shell_test.dart`.
- Tests and Windows/Android builds have **not** been run in this environment because the Flutter/Dart SDK is unavailable here.
- Backend endpoints, authentication, permissions, offline behaviour, QR scanning, printing, encrypted local storage and physical-device behaviour remain unverified.
- The existing POC hardware verification items remain release gates; creating this separate frontend workspace does not mark those gates as passed.
- Do not merge, deploy, connect to production endpoints or apply database migrations as part of this scaffold.

## Next implementation slices

1. Add the approved bilingual app shell and sign-in UI without assuming the auth endpoint works.
2. Define a typed API boundary from the documented contracts, with explicit timeout, malformed-response, unauthorised and unavailable states.
3. Continue implementing department screens incrementally, keeping UI presentation separate from API adapters and server-authoritative permissions. Production, Sales, Purchases, Warehouse, Quality, Maintenance and Dispatch Workbenches are implemented as initial presentation-only screen slices.
4. Add contract/widget tests and verify Windows and Android builds when a Flutter SDK/CI runner is available.
