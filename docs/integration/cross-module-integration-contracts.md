# Factory ERP — cross-module integration contracts

Status: implementation checkpoint, 2026-12-25. This document records implemented contracts and remaining integration work. It does not change the approved department ownership model.

## Ownership boundaries

- Purchase Management owns suppliers, purchase orders and goods receipts.
- Warehouse Management owns inward records, stock balances, reservations, movements and stocktakes.
- Quality Management owns inspection records, dispositions and quality decisions.
- Production Management owns job cards, production execution and downtime.
- Maintenance Management owns breakdowns, repairs and technician work.
- Sales Management owns customer records and, once implemented, customer orders.
- Dispatch Management owns loading, transporter, dispatch checks and dispatch execution.
- Admin Management owns system-wide audit/oversight; it does not replace department source records.

Cross-department visibility is read-only unless a separately approved action grants write authority. A module must not create a second authoritative copy of another module's records.

## Purchase goods receipt → Warehouse physical inward

Warehouse validates Purchase goods-receipt line facts through the read-only `PurchaseGoodsReceiptLineLookup` integration port. The inward remains `AWAITING_QUALITY` and does not create a stock movement.

## Quality disposition → Warehouse stock availability

The dedicated inward inspection workflow is separate from Job Card reports, special-attention cases, Incoming Kraft Paper and PDI forms.

1. Warehouse creates the inward and leaves it in `AWAITING_QUALITY`.
2. Quality records one inspection against the exact Warehouse inward and its Purchase goods-receipt line.
3. Quality records `ACCEPT`, `HOLD` or `REJECT`, inspection notes, inspector and inspection time.
4. An `ACCEPT` decision includes an accepted quantity in the inward's checked unit. It may be less than the checked quantity; only that accepted portion is posted. The unaccepted remainder is not made available.
5. `HOLD` and `REJECT` require accepted quantity zero and never post stock.
6. Warehouse locks and updates its own inward status and posts an immutable, idempotent `INWARD` movement for accepted quantity only. The checked-unit quantity is converted using the item's configured conversion to its base unit.
7. The Quality inspection insert, Warehouse status change, movement and audit events participate in the same database transaction. Duplicate inspections and duplicate movement keys are rejected.

Quality owns the decision record; Warehouse owns the inward status and ledger. Quality Inspectors receive the dedicated `quality:inward:inspect` permission; this does not grant general Warehouse write access. The existing `quality:read` pending queue remains read-only.

No inspection thresholds or acceptance criteria are invented by the ERP. The inspector records the actual inspection notes and disposition.

## Remaining cross-module contracts

### Production material issue/consumption → Warehouse ledger
Production job cards and WIP records are implemented independently from the Warehouse stock ledger. The integrated code does not yet reserve, issue, consume or reverse raw-material quantities through Warehouse movements. Production must request reservations/issues through Warehouse; Warehouse remains authoritative for stock balances.

### Maintenance spare parts → Warehouse ledger
Maintenance records breakdown/repair work and technician activity. A complete technician-confirmed spare-part usage and stock-deduction workflow is not yet connected. Deduction must occur only after the approved confirmation step.

### Sales orders → Production job cards → Dispatch
Sales currently contributes customer-directory functionality only; it does not yet implement a Sales Order lifecycle. Production and Dispatch references are not yet validated links to an authoritative Sales Order.

### Quality clearance and Finished Box Storage → Dispatch
Keep Box Quality, Finished Box Storage and Dispatch as distinct workflows. The full Finished Box Storage workflow and authoritative quality-cleared quantity handoff remain outstanding.

### Admin/CEO factory-wide overview
The integrated Admin slice provides audit search and recent activity, not the full factory-wide KPI/Action Required/analytics dashboard.

## Verification boundary

- The user has deferred tests, builds and CI until credits reload. No tests/builds/CI are run as part of this implementation step.
- Before merge or deployment, run the consolidated PostgreSQL Flyway/migration and module integration suite, Flutter analyze/tests, Android build and Windows build on the approved disposable environment.
- Do not run migrations on a production database as part of this development step.
