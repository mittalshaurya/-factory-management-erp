

## V33 — Dispatch Transport Master registry (2026-12-26)

- Added Dispatch-owned transporter, vehicle and driver master tables with unique transporter codes/vehicle registrations, optional vehicle/driver transporter association, soft deactivation and audit events.
- Added read/create/deactivate API endpoints. A dedicated dispatch:transport:manage permission is Admin-only; no other role is granted automatically.
- Added master-backed shipment transport assignment by IDs. Assignment validates active records and transporter associations, then snapshots master data into the existing shipment fields so historical shipment details do not change when a master record is later edited/deactivated.
- Driver licence/identity document data is deliberately not collected. All three tables are registered for factory-to-Gurgaon replication.
- Source-only; V33 unapplied, tests/builds/CI deferred, no merge/deployment.


### Approved baseline decisions clarified — 2026-12-26
- Existing Production Job Cards retain the exact immutable Box Specification and quantity basis captured at creation. A later Sales Order amendment creates a review obligation but does not silently rewrite an active Job Card. The Production Manager acknowledges review; a changed production basis requires a separately created Job Card against the newly approved Sales version, subject to remaining order quantity and existing cancellation/closure controls.
- CEO access is approved for the existing dedicated CEO role and remains strictly read-only: dashboard summary, bounded metadata-only activity and consolidated operations aggregates only. It does not grant Employee records, full Audit access or operational write permissions. No account is automatically assigned; Admin assigns an existing account through the audited role workflow.


## V34 — Sales Manager delegated role (2026-12-26)

- Added SALES_MANAGER with Sales customer, Box Specification and Sales Order read/write permissions only.
- Sales Manager can initiate Sales-owned order/customer workflows; cross-module cancellation holds still require the Production Manager decision, and no Warehouse or Dispatch write permission is granted.
- No employee account is automatically assigned. Admin assigns the role through the audited role-change workflow.
- Source-only V34; no tests/builds/CI, migration application, merge or deployment.


## V35 — Procurement rates and Production material-cost estimate (2026-12-26)

- Purchase Order lines now accept optional unit rate and currency code (default INR). Existing purchase records without rates remain valid.
- Production consumption records snapshot the originating reel's procurement unit rate converted to item base unit and computes material cost for consumed plus wastage quantity. Unused returned quantity is excluded.
- Cost is explicitly a management estimate before tax/freight/landed cost and excludes labour/overhead/accounting postings. No rate is inferred where none was entered; currency codes remain explicit.
- Source-only V35; no tests/builds/CI, migration application, merge or deployment.


## V36 — Sales Order commercial terms (2026-12-26)

- Added append-only commercial terms revisions for Sales Orders: per-order-unit rate, currency, quantity/unit snapshot and pre-tax order value. Each revision references the Sales Order revision it priced.
- Sales Manager/Admin can add terms only while an order is open. Existing orders may remain unpriced; changes append history rather than rewriting prior terms.
- This is a pre-tax commercial value record, not invoicing, tax, payment or accounting. Explicit currencies are preserved and never combined. The new table is registered for factory-to-Gurgaon replication.
- Source-only V36; no tests/builds/CI, migration application, merge or deployment.


## CEO commercial dashboard estimate (2026-12-26)

- Admin/CEO read-only operations dashboard now includes current-revision Sales Order value totals by currency, unpriced open-order count, Production material-cost estimates by currency and unpriced consumption count.
- Stale commercial terms after a Sales Order amendment are excluded until a new terms revision is recorded. Cancelled orders are excluded; currency totals are not combined.
- Profitability remains unavailable because current estimates exclude tax, freight, landed costs, labour, overhead and other accounting items. No margin or accounting claim is made.
- Source-only dashboard change; tests/builds/CI not run.


## Cost/value numeric precision hardening (2026-12-26)

- Widened V35 base-unit cost and material-cost numeric precision to accommodate item conversion factors and high-volume quantity multiplication without avoidable overflow.
- Widened V36 order value precision for large order quantities and unit rates. No existing data is changed; migrations remain unapplied.


## V37 — Sales Order number generation (2026-12-26)

- Added a database sequence and default generated Sales Order format SO-YYYY-NNNNNN when the caller does not supply a number. Explicit factory-provided numbers remain supported; uniqueness conflicts remain rejected.
- Source-only V37; no tests/builds/CI, migration application, merge or deployment.

- Transporter, vehicle and driver master records support audited updates as well as creation/listing/soft-deactivation. Historical shipment snapshots are not rewritten by later master changes.


## V38 — Sales Order confirmation gate (2026-12-26)

- Added an explicit Sales Order confirmation action. New orders start DRAFT; Sales Manager/Admin confirmation appends an immutable order version and audit event.
- Production Job Card creation and Dispatch Request creation now require CONFIRMED. Amending a confirmed order returns it to DRAFT until reconfirmed; existing Job Cards retain their immutable production basis and existing Production review gates.
- Admin-approved customer-return redelivery may create a follow-up Dispatch Request from the reopened DRAFT order as a narrow exception.
- V38 migrates existing DRAFT orders with linked Job Cards or active Dispatch Requests to CONFIRMED so in-flight work is preserved.
- Source-only; no tests/builds/CI, migration application, merge or deployment.

- The Production-to-Warehouse return movement ID is stored as a scalar reference rather than a cross-module FK, avoiding event-order coupling during one-way replication of same-transaction changes.


## V39 — Shared cross-module encrypted attachments (2026-12-26)

- Added shared attachment APIs for Purchase Orders/receipts, Quality reports/inspections, Warehouse inwards/stocktakes, Maintenance breakdowns and Dispatch shipments.
- JPEG, PNG and PDF are validated by file signature. Binary objects remain encrypted outside PostgreSQL using the existing versioned AES-256-GCM key provider; metadata, checksums, owner references and archive history are stored in PostgreSQL.
- Upload/list/download/archive enforce each owning module's existing permissions. Admin-only key rotation uses copy-on-write and retains prior encrypted objects. Owner record types are allow-listed and validated.
- Metadata is registered for factory-to-Gurgaon replication; outbound sync copies encrypted objects before metadata events. Existing machine-specific attachment endpoints remain intact.
- Source-only V39; no tests/builds/CI, migration application, merge or deployment.


## V40 — Department manager roles (2026-12-26)

- Added PURCHASE_MANAGER (Purchases read/write), WAREHOUSE_MANAGER (Warehouse read/write) and QUALITY_MANAGER (Quality read/report/special-attention review).
- Quality instrument management remains Admin-only. No account is automatically assigned; Admin uses audited role assignment.
- Source-only V40; no tests/builds/CI, migration application, merge or deployment.

- Shared attachment coverage includes Sales Orders, Sales Dispatch Requests and customer-return records under Sales order permissions.

- Shared attachment owner types now include Production Job Cards, stage records and rework records under Production permissions.


## Backend source-development completion checkpoint — 2026-12-26

**Status: 100% of the currently defined operational ERP backend source-development scope is implemented on this branch.** This is a source-development status, not a test, deployment or production-readiness claim.

### Completed source scope
- Sales Orders, versioned Box Specifications, generated numbering, explicit confirmation/reconfirmation, immutable amendments, Production review, dispatch requests, delivery confirmation, returns and cancellation dispositions.
- Purchase Orders, Goods Receipts, optional procurement rates and source-to-Warehouse validation.
- Production Job Cards, WIP/stages/bundles/rework, BOM planning, Warehouse issue reconciliation, actual consumption/wastage and unused-material returns, buffer WIP transfers, machine availability and Quality-gated completion.
- Quality reports/forms, inward and finished-box inspection, special-attention workflows and cross-module dispositions.
- Warehouse immutable ledger, inward/reel tracking, reservations, transfers, stocktakes, material issue/return, finished-box QR and customer-return handling.
- Dispatch shipment lifecycle, Quality PDI, Warehouse allocation/loading/factory exit, scanned-box return before in-progress cancellation, approver role, transport master CRUD and capacity validation.
- Maintenance breakdowns, machine registry/QR, preventive maintenance, spare parts, machine attachments, shared encrypted record attachments and key rotation.
- Admin/CEO read-only operations/commercial summaries, module-scoped manager roles, audit events and factory-to-Gurgaon one-way replication source.

### Added schema sequence
- V31–V40 are present in source, including material consumption, Dispatch approvals/transport masters, Sales/manager roles, procurement and commercial pricing, generated Sales numbering, confirmation lifecycle, shared encrypted attachments and department manager roles.
- New attachment and Production/Sales records are included in factory-to-Gurgaon replication; encrypted attachment objects are copied before metadata events.

### Explicit boundaries — not backend source-development blockers
- Tests, builds and CI were not run under the existing CI-credit deferral. No Flyway migration was applied to any database. No merge, deployment or live synchronisation activation occurred.
- Factory/Gurgaon hosts, HTTPS/network access, DB grants, shared tokens, node IDs, key provisioning, backups, key escrow, RPO/RTO and failover operations still require environment setup and operational verification.
- Costing is the approved initial management-data foundation: procurement rates, consumed/wastage material-cost snapshots and Sales pre-tax order values by currency. Full statutory accounting, GST/tax, invoicing, payments, labour, freight/landed costs and overhead costing are not represented as complete.
- One Sales Order retains one immutable Box Specification version; multiple Job Cards and Dispatch Requests are supported. A multi-specification Sales Order line model is not part of this baseline.
- Factory-exited shipments remain protected from cancellation; customer returns use the existing Warehouse/Quality/Sales return workflow. No stock is silently restored or rewritten.

**Source-completion checkpoint commit:** `0efe5cb28c271e17845ed0d3a8d3a1b303e8f122`. This is the commit that recorded the backend source-completion assessment, not a claim about the current branch tip. Subsequent commits may update documentation without changing that source checkpoint. All new migrations remain unapplied; source is not verified or production-ready until the deferred test/build/CI and environment gates are completed.
