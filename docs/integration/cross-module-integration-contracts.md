

### Dispatch-owned Transport Master registry — V33
- Added reusable Transporter, Vehicle and Driver records owned by Dispatch. Transporter codes and vehicle registration numbers are unique; vehicles and drivers may be associated with a transporter.
- Admin manages creation/deactivation; Dispatch readers can list active and inactive history. Deactivation is soft and historical shipment snapshots remain unchanged.
- A new shipment transport-assignment endpoint accepts master-record IDs, validates all three records are active and rejects vehicle/driver associations that conflict with the selected transporter. It then writes the existing immutable shipment snapshots and references; the legacy snapshot endpoint remains for compatibility.
- No driver licence or identity-document fields were added. V33 registers all three master tables for factory-to-Gurgaon replication.


### Approved baseline decisions clarified — 2026-12-26
- Existing Production Job Cards retain the exact immutable Box Specification and quantity basis captured at creation. A later Sales Order amendment creates a review obligation but does not silently rewrite an active Job Card. The Production Manager acknowledges review; a changed production basis requires a separately created Job Card against the newly approved Sales version, subject to remaining order quantity and existing cancellation/closure controls.
- CEO access is approved for the existing dedicated CEO role and remains strictly read-only: dashboard summary, bounded metadata-only activity and consolidated operations aggregates only. It does not grant Employee records, full Audit access or operational write permissions. No account is automatically assigned; Admin assigns an existing account through the audited role workflow.


### Sales Manager role and delegated Sales operations — V34
- Added SALES_MANAGER with only Sales customer, Box Specification and Sales Order read/write permissions. This includes creating/amending orders, customer directory management, dispatch request creation, customer delivery confirmation and Sales-owned cancellation initiation.
- Production cancellation disposition remains exclusively with the dedicated PRODUCTION_MANAGER role; Warehouse stock and Dispatch execution remain owned by their modules. The Sales Manager role grants no Production, Warehouse, Quality, Finance, Employee or Audit permissions.
- No account is assigned automatically; Admin must assign the role to an existing authorised employee through the audited role workflow.


### Operational raw-material cost estimate — V35
- Purchase Order lines may capture an optional unit rate and three-letter currency code (INR by default). Existing PO lines remain valid with no rate.
- Production consumption snapshots the original reel's Purchase Order unit rate converted to the item's base unit, and calculates material cost for consumed plus wastage quantities. Unused returned material is excluded.
- This is an operational material-cost estimate only. It excludes taxes, freight/landed costs, labour, overhead and accounting postings; missing procurement rates produce a null cost, never a guessed value. Currency totals must not be combined across currencies.


### Sales commercial terms — V36
- Added append-only Sales Order commercial terms with per-order-unit rate, explicit three-letter currency, quantity/unit snapshot and pre-tax order value. Each terms revision also records the Sales Order revision it priced.
- Terms can be added only while the Sales Order is open (not CLOSED/CANCELLED); changes append a new terms revision and preserve history. Existing Sales Orders remain valid without a price.
- This is commercial quotation/value data only; it is not an invoice, tax calculation, receivable, payment or accounting ledger. Currency totals are never combined across currencies.


### CEO commercial and material-cost visibility
- The read-only operations dashboard now reports latest current-revision Sales Order pre-tax values by currency, unpriced open-order count, Production material-cost estimates by currency and unpriced consumption count.
- Sales terms are included only when their Sales Order revision still matches the current order revision. Cancelled orders are excluded. Currency totals remain separate.
- Profitability remains unavailable: purchase estimates exclude tax/freight/landed cost and Production material cost excludes labour, overhead and wider operating costs. No accounting or margin claim is made.


### Cost/value precision hardening
- V35 stores base-unit procurement cost at six decimal places with sufficient precision for approved item conversions; material-cost values use a wider numeric precision to avoid overflow when multiplying high-volume quantities by converted unit costs.
- V36 Sales Order pre-tax order values use wider numeric precision for large order quantities and unit rates.


### Sales Order numbering default — V37
- Sales Order number is now optional on create. When omitted, the API generates SO-YYYY-NNNNNN using a database sequence; explicit manually supplied order numbers remain supported and retain the existing uniqueness check.

- Transporter, vehicle and driver master records now also support audited updates as well as create/list/soft-deactivate. Existing shipment snapshots remain unchanged when master details are updated.


### Sales Order confirmation lifecycle — V38
- New Sales Orders remain DRAFT until a Sales Manager/Admin confirms them. Confirmation appends a Sales Order version and audit event.
- Production Job Card creation and new Dispatch Requests require CONFIRMED status. An amendment to a confirmed order returns it to DRAFT and requires reconfirmation; linked Production Job Cards retain their immutable basis and continue through the existing review workflow.
- Admin-resolved customer-return redelivery may create its follow-up Dispatch Request while the reopened order is DRAFT; this is a narrowly scoped exception after the explicit return disposition.
- V38 upgrades existing DRAFT orders that already have linked Job Cards or non-cancelled Dispatch Requests to CONFIRMED, preserving in-flight work. New unrelated draft orders are not auto-confirmed.

- The link from a Production reconciliation to its Warehouse return movement is a scalar reference rather than a cross-module FK. This avoids replication-order coupling for two events committed in the same source transaction; Warehouse remains authoritative for the movement.


### Shared cross-module record attachments — V39
- Added one encrypted attachment service for Purchase Orders/receipts, Quality reports/inspections, Warehouse inwards/stocktakes, Maintenance breakdowns and Dispatch shipments. JPEG, PNG and PDF are accepted by content signature, not client MIME header.
- Binary files remain outside PostgreSQL, encrypted with the existing versioned AES-256-GCM key provider; metadata, checksum, owner module/type/record, uploader and archive history are stored in PostgreSQL. Files are size-limited and owner-only storage permissions are checked where POSIX is available.
- Upload/list/download/archive permissions are checked against the owning module's existing permissions. Key rotation is Admin-only and retains the previous encrypted object. Record IDs are scalar references and are validated against a fixed owner-table allow-list.
- V39 registers attachment metadata for factory-to-Gurgaon replication; the outbound worker transfers encrypted objects before their metadata events. Existing machine-specific attachment APIs remain supported.


### Department manager roles — V40
- Added PURCHASE_MANAGER, WAREHOUSE_MANAGER and QUALITY_MANAGER with their own module read/write/review permissions. Quality Manager can review special-attention cases but does not receive instrument-management permissions.
- No employee account is assigned automatically. Admin assigns each role to an existing authorised account through the audited role workflow.

- Shared attachment coverage also includes Sales Orders, Sales Dispatch Requests and customer-return records under the Sales module's existing order read/write permissions.

- Shared attachments also support Production Job Cards, stage records and rework records, using Production read/record permissions.


### Record-level attachment permission hardening
- Shared attachment write permissions are resolved by record type: Quality inward/finished-box/special-attention records use their dedicated permissions; Production stage/rework records use their dedicated permissions; Dispatch transporter/vehicle documents require transport-master management. Other module records use their owning module's write permission.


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

**Latest branch head:** 0efe5cb28c271e17845ed0d3a8d3a1b303e8f122. All new migrations remain unapplied; source is not verified or production-ready until the deferred test/build/CI and environment gates are completed.
