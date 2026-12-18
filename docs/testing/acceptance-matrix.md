# Initial-release acceptance matrix

These are planned tests. None is marked passed until executed and evidenced.

## Accounts, permissions and audit

- [ ] Individual employee accounts identify the actor for every transaction.
- [ ] Employees cannot edit another employee's submitted record.
- [ ] Admin can view/edit all records; before/after values, timestamp, actor and affected record are audited.
- [ ] Own-record correction is possible within one hour; each resubmission creates immediate Admin change alert and daily change report.
- [ ] Post-window correction requires reason, named fields and Admin approval; only named fields are editable for 30 minutes from opening; submit/close/expiry locks the record.
- [ ] Delegate grants are action-specific, revocable and audited.
- [ ] Admin override requires reason and preserves original and resulting decisions.

## Sales and customer orders

- [ ] Paras and Others are separate Sales sections backed by shared customer/order master data.
- [ ] Sales assignment populates Dispatch with order details and required quantity.
- [ ] One Sales Order can link multiple Job Cards.
- [ ] Post-Job-Card order amendments preserve prior versions and flag Production review.
- [ ] Cancellation after reservation releases stock through a Warehouse movement and leaves history.
- [ ] Customer delivery confirmation is recorded by Sales separately from transporter updates.

## Purchases and inward

- [ ] Multi-line PO tracks ordered, received, rejected and outstanding quantity per line.
- [ ] Partial deliveries create separate Goods Receipts and preserve PO balance.
- [ ] Unchecked/held/rejected goods cannot be issued to production.
- [ ] Supplier returns/replacements remain linked to the original receipt.
- [ ] PO/receipt/invoice discrepancies are retained and routed for authorised review.

## Warehouse and inventory

- [ ] Reel identity and remaining balance update correctly after partial issue.
- [ ] Issue greater than available stock is blocked in normal operation.
- [ ] Finished-box reservations prevent double allocation.
- [ ] Location transfers preserve total quantity.
- [ ] Stocktake records book quantity, physical count, variance, counter, date and approval.
- [ ] Adjustments and write-offs are reasoned, approved and audited.

## Production and WIP

- [ ] Corrugation on Day 1 can feed printing/slotting/pasting on Day 2 with zero Day 2 corrugation.
- [ ] Corrugated WIP is a combined balance; pallet is a physical transfer reference.
- [ ] Issue to printing/slotting deducts WIP immediately.
- [ ] Printing/slotting handoff to gluing does not require routine intermediate storage.
- [ ] Bundling precedes inspection and one bundle contains 25 boxes.
- [ ] Stage output, wastage and rework reconcile by Job Card, stage and actual operation date.
- [ ] Job Card cannot complete before required stage, quantity and Quality clearance conditions are met.

## Quality

- [ ] Digital report fields match each applicable source form; forms print in the existing layout.
- [ ] Routine report is recorded by Quality Inspector and appears to Admin without a routine in-charge approval or immediate alert.
- [ ] Five individual observations are preserved on forms that have five observation columns.
- [ ] One out-of-tolerance observation triggers special attention even if the average passes.
- [ ] Secondary report, Inspector decision and Admin review/override remain separately traceable.
- [ ] Reports are retrievable by date and Job Card.
- [ ] Current instrument calibration status is based on verified physical records, not stale sample dates.

## Maintenance

- [ ] Operator reports breakdown; Maintenance technician creates the formal record.
- [ ] Technician records repair work, actual parts used and test result.
- [ ] Machine stays unavailable and breakdown open until technician confirms operational status.
- [ ] Spare-part deduction equals parts confirmed used.

## Dispatch and delivery

- [ ] Warehouse owns allocation; Dispatch receives pre-populated order details.
- [ ] Partial dispatch requires Admin/delegate approval for each specific partial shipment/quantity.
- [ ] Later partial shipments require fresh approval; remaining order balance remains linked and Sales decides its handling.
- [ ] Dispatch quantity change after allocation requires Admin/delegate approval.
- [ ] Critical failure blocks loading; permitted minor-failure override is reasoned and audited.
- [ ] Actual loaded quantity, vehicle/driver/transporter details and one challan per shipment are linked.
- [ ] Dispatch Completed and Customer Delivery Confirmed remain separate statuses.
- [ ] Quantity discrepancies keep Dispatch/Sales evidence separate; Admin resolves unresolved disputes.
- [ ] Returns/refused deliveries remain linked exceptions; returned boxes are not saleable until Warehouse/Quality disposition.

## Security, offline and recovery

- [ ] Windows and Android clients use the secured API; neither can connect directly to the database.
- [ ] QR/barcode scan resolves the right reel, batch, machine, job or shipment subject to permissions.
- [ ] Internet loss does not stop LAN users.
- [ ] LAN/server loss only queues permitted low-risk entries; sensitive stock/approval actions require server validation.
- [ ] Reconnect uses idempotent event IDs; conflicts do not silently overwrite stock or approvals.
- [ ] Remote Admin/CEO uses MFA, VPN/HTTPS and revocable access; database is never public.
- [ ] Gurgaon replica/standby has measured lag and deliberate failover safeguards.
- [ ] Local and off-site backups are restored successfully and measured against approved RPO/RTO.
- [ ] Language switch works in English/Hindi without changing stored business data.
- [ ] Existing report print layout is preserved with the same permission checks as screen access.
## Employee & User Management database migration

- [x] GitHub Actions run #54 positively identified the disposable service as PostgreSQL 19.0.
- [x] Flyway applied the V1 employee/user schema and all expected seed data on the fresh disposable database.
- [x] Expected schema objects, including the employee-code sequence and active-QR uniqueness index, exist after migration.
- [x] A second Flyway migrate call was idempotent and reported exactly one applied migration with none pending.
- [x] The test ran only against the disposable CI service; the user's local database was not accessed and application Flyway remains disabled by default.

**Compatibility note:** Flyway 12.11.0 passed this project's PostgreSQL 19.0 migration test, but logs that PostgreSQL 19 is newer than the latest verified version (18). This is not vendor certification.
## Employee & User Management integration tests

**Evidence:** GitHub Actions run #65 passed the full suite (12 tests total; 0 failures, 0 errors, 0 skipped).

- [x] An EMPLOYEE account can access its own profile but cannot access the employee directory without `employee:read`.
- [x] Disabling an account invalidates an existing authenticated session on its next request.
- [x] Resetting an account password invalidates the previous session.
- [x] A reset-password login is restricted until the employee changes the password; access resumes after the change.
- [x] Employee archive revokes the linked login and active QR while preserving attendance and audit history.
- [x] Employee restore does not automatically re-enable the login or restore revoked QR codes.
- [x] PostgreSQL rejects duplicate attendance records for the same employee and date.
- [x] A failed initial wage setup rolls back the employee insert and its audit event in the same transaction.
