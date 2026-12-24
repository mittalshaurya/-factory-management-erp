# Master Data and Warehouse Foundation — Design

**Date:** 2026-12-21
**Status:** Implementation design for the first Phase 2 increment. Approved operational boundaries are inherited from the canonical requirements; this does not approve new department roles or change database/client architecture.

## Goal

Create the reusable master-data capability needed by Purchases and Warehouse: units of measure, item masters with specification notes, item-specific unit conversions, and storage locations. This creates stable references before purchase orders, goods receipts or stock movements are built.

## Approved scope and boundaries

- Use the existing Java 25 / Spring Boot 4.2.0 / Maven API and PostgreSQL data store.
- Keep all database access inside the secured backend API.
- Keep Flutter work inside the disposable POC until production-client adoption is separately approved.
- Admin has system-wide authority and every Admin edit remains auditable.
- Until a finer role/department permission matrix is approved, new master-data operations are Admin-only. Warehouse department assignment alone does not grant permission.
- No hard delete: master records are deactivated so later transactions can preserve references.
- Do not preload or invent factory units, item codes, stock quantities, suppliers, locations, prices, specifications or tolerances.
- Keep raw-material stock, finished-box storage and Dispatch allocation separate.

## First increment

### Units of measure

Fields: code, display name, decimal places (0–6), active state and timestamps. Codes are trimmed and normalised to uppercase. Units cannot be hard-deleted. An in-use unit cannot be deactivated while referenced by an active item base unit or active conversion.

### Item master

Fields: item code, name, descriptive category, base unit, specification notes, active state and timestamps. Category/specification remain descriptive text; this increment does not infer a fixed item taxonomy or numerical tolerance rules. Item code is unique and normalised. An inactive unit cannot be selected by an active item.

### Item-specific unit conversions

Each item receives a base-unit conversion of exactly 1.000000 automatically. Alternate conversions are stored per item as a positive factor to the base unit. A conversion is unique per item and unit. Factors are Admin-entered; no conversion such as kg-to-bag, metre-to-roll or sheet-to-piece is seeded or inferred. Factors use PostgreSQL NUMERIC(20,6) and Java BigDecimal.

### Storage locations

Fields: code, name, descriptive location type, optional parent location, description, active state and timestamps. Locations can be nested, but self-parenting and cycles are rejected. No real rack/bin hierarchy is seeded. A parent with active children cannot be deactivated.

## API and access

- GET /api/masters/units — list units.
- POST /api/masters/units — create a unit.
- PUT /api/masters/units/{id} — update unit name, precision or active state.
- GET /api/masters/items — list items.
- POST /api/masters/items — create an item and its base-unit conversion.
- PUT /api/masters/items/{id} — update item master.
- GET /api/masters/items/{id}/conversions — list conversions.
- POST /api/masters/items/{id}/conversions — add an item-specific alternate-unit conversion.
- GET /api/masters/locations — list locations.
- POST /api/masters/locations — create a location.
- PUT /api/masters/locations/{id} — update location.

New permission codes: master:read and master:write, assigned to the existing ADMIN role only. EMPLOYEE receives neither. No new role or delegate is introduced.

Successful create, update and deactivate operations write an audit event with actor, entity, reason where supplied, and before/after values in the same transaction.

## Explicitly not in this increment

- Supplier/customer/machine masters.
- Purchase orders, approvals, supplier bills, goods receipts, receiving quality decisions, supplier returns or reconciliation.
- Stock balances, reels/lots, QR/box identifiers, stock movement postings, opening stocktake, issue, transfer, reservation, adjustment or negative-stock handling.
- Finished-box storage and Dispatch.
- Production, Quality forms, Maintenance and Sales workflows.
- Applying migrations to the user's local database, production deployment or production-client adoption.

These capabilities remain in Phase 2 or later and must preserve the approved ownership boundaries.

## Acceptance criteria

1. Only Admin can list or mutate master records; unauthorised employee sessions receive 403.
2. Duplicate unit, item and location codes are rejected consistently.
3. Unit precision is limited to 0–6; invalid codes, names and blank values are rejected.
4. Item creation requires an active base unit and automatically adds exactly one base conversion with factor 1.
5. Alternate conversions are positive, unique per item, use active units and never mutate the base conversion.
6. In-use units and parent locations with active children cannot be deactivated.
7. Location self-parenting and ancestor cycles are rejected.
8. Create/update/deactivate actions write audit records with actor and before/after snapshots.
9. Deactivation preserves records and references; no hard-delete endpoints exist.
10. V2 migration is verified only on the disposable PostgreSQL CI service; Flyway remains disabled by default locally.

## Real-world data still required

The factory must later provide actual unit names, item codes/categories/specifications, conversion factors, and the storage-location hierarchy. Opening stock quantities come from a separately reconciled opening stocktake. These are setup inputs, not defaults to invent in code.