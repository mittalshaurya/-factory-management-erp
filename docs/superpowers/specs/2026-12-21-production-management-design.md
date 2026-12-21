# Production Management — Design Proposal

**Status:** Backend implementation in progress. Shaurya explicitly approved the additive Production PostgreSQL schema, migration, entities and APIs on 2026-12-21. The implementation is isolated on the feature branch and configured for disposable PostgreSQL 19 CI verification; local/production databases remain untouched.

**Implementation branch:** `feature/production-management-java`  
**Base:** `feature/employee-user-management-java` at `7f374200faa262ad8c46b185b00a94e896a1ca3f`  
**Architecture:** Java 25, Spring Boot 4.2.0, Maven, PostgreSQL, secured REST API; independent feature branch. Flutter Windows/Android client integration remains out of this module branch.

## 1. Module responsibility

Production owns:
- Production Job Cards and their production-side planning/scheduling.
- Stage execution records by Job Card, stage and actual operation date.
- Corrugated-sheet work-in-progress (WIP) quantities and their production-side movements.
- Production output, wastage, rework records and stage quantity reconciliation.
- Bundling records before the separate Quality inspection workflow.

Production does not own customer orders, raw-material/finished-goods stock balances, supplier purchasing, Quality decisions, maintenance breakdown closure, dispatch allocation or delivery. Those remain with Sales, Warehouse/Stock, Purchase, Quality, Maintenance and Dispatch respectively.

## 2. Approved workflow

1. Sales creates an order. Production creates/accepts one or more Job Cards against that order when taking the order into planning. A Job Card retains the order reference and a snapshot/version of the box specification used for the run.
2. The Job Card remains unreleased until required material readiness is confirmed by the Warehouse/Stock process. This branch uses an external material-readiness reference/status; it must not read or update unfinished Stock tables.
3. Production plans the sequence and records each operation on its actual date, with the applicable shift, machine and responsible operator.
4. **Corrugation** records the corrugated-sheet output. The physical transfer to storage is recorded as a WIP movement; an optional pallet reference is descriptive only.
5. Corrugated-sheet WIP is maintained as a combined quantity, not as separate pallet-level stock balances. WIP remains traceable to its originating Job Card.
6. **Printing and slotting** are one combined operation. Issuing sheets deducts the issued quantity from available combined WIP immediately. The issue records actual timestamp, Job Card, quantity, shift, operator and destination machine/operation. Unused-sheet returns are deferred from the initial release.
7. Printed/slotted sheets pass directly to **pasting/gluing**. There is no routine intermediate storage transaction.
8. Pasted boxes pass through **bundling** before Quality inspection. One bundle contains exactly 25 boxes.
9. Production records output, wastage and rework by Job Card, stage and actual date. Quantities must reconcile in explicit units; no unapproved sheet-to-box conversion is assumed.
10. Quality alone records inspection outcomes. Production can link to an external Quality report/disposition reference, but must not create or alter pass/fail/rework decisions.
11. A Job Card cannot be completed until required stage entries, quantity/wastage reconciliation and Quality clearance are satisfied. Rework remains linked to the original Job Card and its defect/hold history.

## 3. Core business rules

- Different stages may be active on different days. Day 2 may have zero corrugation while using WIP produced on Day 1.
- Stage output is recorded at Job Card/stage/actual-date level, not at individual-box level by default.
- Pallet transfer is a physical-handling reference and must not split the combined WIP balance into pallet stock ledgers.
- A WIP issue is posted atomically with the corresponding balance reduction; an ordinary issue cannot make WIP negative.
- A correction to a posted WIP movement is a linked reversal/adjustment with reason and audit history. The original posting is never deleted or overwritten. Reversals are blocked after Printing/Slotting is recorded because the combined WIP model does not attribute downstream consumption to individual receipts.
- Rework has a traceable link to the original Job Card and relevant defect/hold reference. Quality records the inspection outcome for each pass/fail.
- Standard routing is Corrugation → combined Printing/Slotting → Pasting/Gluing → Bundling → Quality handoff. Bypasses require an explicit audited exception.
- Production must not silently change a box-specification snapshot after production has relied on it. Sales amendments are versioned and flagged for Production review.
- Warehouse is the authority for raw-material and finished-goods stock. Production's combined corrugated WIP is a production-process quantity and must be reconciled with Warehouse at the later integration boundary.
- Existing system-wide employee ownership/edit-window/audit rules and Admin override authority remain in force; this module must not create an alternate correction policy.

## 4. Implemented logical records and persistence

The additive schema currently represents these concepts. The V4 migration creates the initial tables; V5 adds a unique linked-reversal reference to WIP movements. Migration numbering must be reconciled when parallel module branches are integrated.

| Logical record | Purpose |
| --- | --- |
| Production Job Card | Sales-order reference, job reference, specification snapshot/version, planned quantity, planned dates and lifecycle state |
| Production Schedule Entry | Not implemented; detailed scheduling remains a later scoped increment |
| Production Stage Run | Job, stage, actual date/time, operator, machine, output quantity, wastage quantity, unit and completion evidence |
| Corrugated WIP Movement | Job-linked corrugation receipts, physical storage transfers, printing/slotting issues and linked corrections |
| Production Bundle | Job, bundling date/time, bundle count and the fixed 25-box rule |
| Rework Record | Original Job Card, external defect/hold reference, affected quantity, rework pass and Quality disposition reference |

Cross-module values (Sales Order, Quality report/disposition, Warehouse material-readiness, machine master, shift master and employee master) are kept as references until their owning modules are integrated. The module must not create duplicate owner records or alter other modules' tables.

## 5. Implemented API boundary and deferred endpoints

Implemented secured REST resources:
- `/api/production/job-cards`
- `/api/production/job-cards/{id}/schedule` (not yet implemented)
- `/api/production/job-cards/{id}/stage-runs`
- `/api/production/job-cards/{id}/corrugated-wip` (current balance and immutable movement history)
- `/api/production/corrugated-wip/movements/{movementId}/reverse` (audited, linked reversal; original movement remains intact)
- `/api/production/job-cards/{id}/bundles`
- `/api/production/job-cards/{id}/rework`
- `/api/production/reports/daily-output?date=YYYY-MM-DD` (actual-date stage records and totals grouped by stage and unit)

A Job Card completion endpoint remains deferred until the owning Quality module exposes a stable clearance contract; Production will not write Quality outcomes. Daily report totals are kept separate by unit; no sheet-to-box conversion is inferred.

All writes must validate ownership, stage routing, unit consistency, quantity bounds and permission checks on the server. The database is reachable only by the backend.

## 6. Permissions and audit

Candidate permission codes:
- `production:read`
- `production:job-cards:manage`
- `production:schedule:manage`
- `production:stage:record`
- `production:wip:issue`
- `production:rework:record`

Do not grant these to every Employee account. Initial seeding should keep access restricted to the Admin role until the user's role/department permission matrix is confirmed. Operator/stage completion actions must identify the authenticated actor and responsible operator. All create/update/submit/issue/reversal/override actions require audit events with actor, timestamp, record reference, reason and before/after values where applicable.

## 7. Acceptance coverage

- Create a Job Card against an external Sales Order reference; preserve specification snapshot and allow multiple Job Cards per order.
- Keep a Job Card unreleased until material readiness is confirmed.
- Record 20,000 sheets on Day 1, then record Day 2 printing/slotting and gluing with zero Day 2 corrugation.
- Record physical pallet transfer without creating pallet-level stock balances.
- Issue a quantity to printing/slotting and verify the combined WIP quantity decreases immediately and atomically.
- Reject an issue that would create negative WIP; verify transaction rollback on failure.
- Verify a WIP correction creates a linked reversal and preserves the original.
- Verify printing/slotting hands directly to gluing with no required intermediate storage record.
- Enforce bundles of 25 boxes.
- Reconcile output, wastage and rework by Job Card/stage/actual date and unit.
- Keep Quality disposition external; Production users cannot record Quality pass/fail.
- Block Job Card completion while mandatory stages, quantity reconciliation or Quality clearance remain unresolved.
- Verify production permissions, ownership rules and audit history.

## 8. Items deliberately not guessed

- Physical report field layouts and any stage-specific measurements.
- Actual shift names/times, machine identifiers and employee-to-user mapping.
- Production/job/batch numbering format.
- Factory-approved quantity units and any conversion between sheets and boxes.
- Numeric standards, quality tolerances, sampling intervals and acceptance rules.
- Detailed stage-bypass approval and rework routing rules beyond the adopted baseline.
- Exact integration contracts with the still-independent Sales, Stock, Quality and Maintenance branches.

## 9. Implementation authorization and safety

Shaurya approved the additive Production PostgreSQL schema, migration, persistent entities and secured REST endpoints. The current branch includes the initial implementation and linked WIP reversal support. CI uses a disposable PostgreSQL 19 service only. Flyway remains disabled by default in application configuration; never apply a migration to the user's local or production database without separate explicit approval and a verified backup. Completion remains blocked on a stable Quality clearance integration contract.