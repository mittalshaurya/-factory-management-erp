# Project overview

## Purpose

Build a secure, local-first ERP for a corrugated-box manufacturing operation at Makhanpur, Firozabad. The system should provide traceable, connected records across factory departments while remaining usable during internet outages.

## Users and devices

- Individual employee accounts with role- and department-based permissions.
- Installed Windows and Android applications.
- Separate Admin and CEO accounts. CEO access is interactive but distinct from Admin authority.
- Exact employee, device, role and shift lists are collected during implementation setup, not guessed.

## Initial-release modules

1. **Sales:** customer/order records; separate Paras and Others sections; order amendments and dispatch assignment.
2. **Purchases:** suppliers, purchase orders, goods receipts, supplier documents and purchase reconciliation.
3. **Warehouse:** authoritative raw-material and finished-box stock, inward/issue/transfer/reservation movements, location and stocktake.
4. **Production:** job cards, schedule, stage execution, daily output, WIP, waste and rework.
5. **Quality:** digitised existing factory reports, observations, inspection outcomes and calibration records.
6. **Maintenance:** operator-reported breakdowns, technician repairs, spare parts and post-repair operational tests.
7. **Dispatch:** shipment preparation, final quality/vehicle checks, loading, challans, transporter updates and exceptions.
8. **Admin/CEO:** system-wide oversight, delegated approvals, audit history and permitted performance views.

## Success conditions

- A Sales Order can be traced through Job Cards, material issues, Quality reports, finished stock, dispatch shipments and customer delivery confirmation.
- Stock movements remain balanced and auditable.
- Quality records match the actual factory forms and can be retrieved by date and Job Card.
- Employees cannot exceed their permissions; Admin actions are fully auditable.
- Factory users continue safe operations when internet connectivity is lost.
- Backup restoration and remote-copy recovery are proven, not assumed.

## Out of scope for the first release

GST/e-invoicing/e-way bills, Tally integration, customer/supplier portals, attendance/payroll/incentives, WhatsApp/SMS alerting and detailed job-cost/profitability calculations.
