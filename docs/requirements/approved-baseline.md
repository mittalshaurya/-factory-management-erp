# Approved operational baseline

This document is a concise repository copy of the approved working requirements. The canonical and complete decision record remains in Notion.

## Shared operating principles

- One central data store, accessed only via a secured backend API.
- Installed Windows and Android clients; English and Hindi UI.
- Individual employee accounts, department/role access and activity history.
- Factory LAN operation during internet outages; remote access and a separately synchronised Gurgaon copy are required.
- Admin has unrestricted view/edit and system-wide override authority. Every Admin edit/override requires an audit record with actor, timestamp, affected record and before/after values where relevant.
- Employees may correct only records they created. Ordinary correction window is one hour; post-window changes require a scoped Admin approval, reason and field list, a 30-minute session and full history.

## Ownership boundaries

- Sales owns customer orders and dispatch-order assignment.
- Purchases owns suppliers, purchase orders and goods-receipt records.
- Warehouse owns authoritative stock balances, inward/issue/transfer/reservation movements and finished-box allocation.
- Production owns job cards, scheduling, production stages, output, WIP and wastage.
- Quality Inspector records Quality reports and inspection outcomes; routine reports do not require a second in-charge approval.
- Maintenance technician records breakdowns, performs repairs, records actual spare parts and tests the machine. A breakdown stays open until the technician verifies operational status.
- Dispatch executes Sales-assigned shipments but does not own stock allocation. Dispatch and finished-box storage are separate functions under the same Production Manager.

## End-to-end flow

1. Sales creates a customer order with box specification, quantity and due date.
2. Production links one or more Job Cards to the order.
3. Warehouse checks raw-material stock; Purchases procures shortages; Warehouse records receipt and issues material.
4. Production records corrugation, stored corrugated WIP, printing/slotting, pasting/gluing, bundling, output, wastage and rework against actual operation dates.
5. Quality performs the applicable factory inspection/report workflow.
6. Approved finished boxes enter Warehouse stock by batch/location and may be reserved against an order.
7. Sales assigns a dispatch request; Warehouse allocates stock; Dispatch prepares and executes a shipment.
8. Quality Inspector records final pre-dispatch box and vehicle inspection. Critical failure blocks loading; minor failure may be overridden only by Admin/authorised delegate under the recorded override rule.
9. Dispatch records actual loading, challan and transporter updates. Dispatch Completed and Customer Delivery Confirmed are separate statuses.
10. Sales confirms customer delivery. Quantity discrepancies remain traceable; Dispatch records transporter findings, Sales records customer findings and Admin resolves unresolved disputes.

## Production-specific rules

- Corrugation may occur on a different date from printing/slotting and pasting/gluing.
- Corrugated-sheet WIP is a combined stock quantity; pallets are physical handling references, not separate stock-ledger balances.
- Issue to printing/slotting deducts combined WIP immediately.
- Printing/slotting hands directly to pasting/gluing; no routine intermediate storage step.
- Boxes pass through a bundling machine before inspection; one bundle contains 25 boxes.
- Job-level inspection formats that contain five observation columns retain the individual observations; averages must not hide an out-of-tolerance observation.
- Unused issued sheets are not routinely returned in the initial version.

## Warehouse and dispatch controls

- Stock movements are the source of truth; balances are derived and reconciled.
- Prevent ordinary negative-stock postings; corrections use linked, reasoned, audited adjustments.
- Partial shipment due to stock shortage requires prior Admin or authorised-delegate approval for the specific shipment/quantity. Subsequent partial shipments require fresh approval.
- Sales decides handling of remaining order quantity after partial dispatch.
- A dispatch quantity change after Warehouse allocation requires Admin/delegate approval; Warehouse remains owner of allocation and stock ledger.
- One delivery challan is created per actual shipment.
- Returned/refused deliveries remain linked exceptions; returns are not saleable stock until Warehouse/Quality disposition.

## Quality reporting controls

- Existing Excel forms are the source of truth. Preserve distinct forms and field labels/measurements; do not create one universal checklist.
- Quality reports are recorded by the Quality Inspector and appear on Admin dashboard without routine in-charge approval or immediate notification.
- Reports are searchable by date and Job Card.
- Special-attention/secondary inspection decisions are separately traceable and subject to Admin review.
- Never invent numerical standards or tolerances where the source says “AS PER STD.”, “AS PER REQ.” or “AS PER SPECS”.

## Employee & User Management — approved first-release scope, 2026-12-18

The initial Employee & User Management module is based on the user's existing Employee Management System, retaining its basic functional level while improving security and data integrity.

Included:
- Employee create, view, search, update, archive and restore.
- Individual user accounts, Admin account management and role/department attributes.
- Basic attendance statuses: Present, Absent, Paid Leave and Half Day.
- Attendance history and correction by Admin/authorised users, with unique employee/date records.
- Basic attendance-based daily-wage calculation preview.
- Employee QR generation, viewing, printing and revocation.
- Printable employment-document capability, conditional on an approved company template.

The legacy app stores a salary value that its calculation code treats as a **daily wage**. The first-release preview preserves: daily wage × (Present days + Paid Leave days + half of Half Day count); Absent contributes zero. It is a calculation preview only, not payment processing or statutory payroll.

Aadhaar is not included in the proposed basic profile because it is highly sensitive and is not required for the agreed basic functions. The old generic contract image is not an approved company template; do not silently carry forward its fixed monthly-salary or 40-hour-week clauses.

This decision supersedes the earlier deferral of basic attendance and salary-preview functions **only inside the Employee & User Management module**. It does not introduce a separate advanced payroll or factory-wide time-and-attendance subsystem.

## Feature phasing outside Employee Management

GST/e-invoicing/e-way bills, Tally integration, customer/supplier portals, WhatsApp/SMS alerting, advanced payroll, incentives, recruitment, performance management and detailed job-cost/profitability remain later-phase or out of scope.

## Remaining real-world inputs

Actual employee/role/shift/device lists, named delegates, current item/customer/supplier/machine/location masters, opening stocktake, live calibration status, actual Quality tolerances/severity matrix, local network metrics, and measured recovery objectives must be collected or tested. These are implementation inputs, not reasons to restart broad requirements gathering.
