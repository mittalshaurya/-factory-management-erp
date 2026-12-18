# Employee & User Management — Module Design

**Status:** First-release scope approved; backend implementation in progress; V1 migration drafted but not applied to the local database  
**Source reviewed:** `Employe managment system 2.zip`, supplied 2026-12-18  
**Target stack:** Java 25, Spring Boot 4.2.0, Maven, PostgreSQL 19; Flutter clients remain the approved Windows/Android direction.

## 1. Purpose

Replace the original standalone Java Swing/MySQL Employee Management System with the first integrated ERP module. Preserve the original system's useful level of functionality while correcting security, data-integrity and maintainability weaknesses. The new module is a secured REST API capability inside the ERP modular monolith; it is not a separate desktop application or separate database.

## 2. Source review findings

The archive contains Java source, UI assets, two MySQL DDL scripts, generated HTML exports, compiled classes, old library archives and MySQL installers. Only source, UI assets and SQL DDL were needed for this review. The connection source file and its HTML export were deliberately not opened, per the user's instruction. Installers, compiled classes and third-party library archives are not candidates for reuse in the ERP.

The two SQL scripts define six legacy tables:
- `employees`: name, address, phone, Aadhaar number, email, salary, designation and employee ID.
- `login` and `adminlogin`: separate username/password tables.
- `att`: employee ID, text date and attendance status.
- `employeeqrs`: employee ID and QR image bytes.
- `deleted`: a duplicate copy of employee profile columns for removed employees.

These are schema-creation scripts only. They contain no employee data export or complete database backup.

### Existing capabilities worth retaining

- Add, view, search and update employee records.
- Remove/archive employees, list previous employees and recover them.
- Create, view and remove login accounts.
- Mark and update attendance; view attendance history.
- Calculate a basic attendance-based wage preview.
- Generate, view, print and delete employee QR codes.
- Display/print an employment-contract page.

### Existing weaknesses to correct

- Separate login tables and plain-text password storage must be replaced by one individual account model with a secure password hash. Passwords must never be viewable by administrators.
- SQL statements built by string concatenation must be replaced by parameterised repository operations.
- Employee, date, wage and attendance values must use appropriate typed database columns and constraints.
- Attendance must be unique per employee per date; dates must be stored as SQL dates, not formatted text.
- Employee removal must not copy profile data into a second table or permanently delete linked history. Use an auditable archive status.
- QR codes must not reveal Aadhaar numbers, contact details or other personal information.
- The generic contract in the old app is a static image, not an employee-specific document. It contains fixed terms such as 40 hours/week and monthly salary wording. Those terms must not silently be treated as the factory's approved legal template.
- The chatbot shortcut is not essential to Employee & User Management and is excluded from the first implementation.

## 3. Approved first-release functionality

| Area | First-release behaviour |
|---|---|
| Employee master | Create, view, search, edit, archive and restore employees. Generate employee code in the system. |
| Employee profile | Full name, address, phone, email, designation, department, joining date and daily wage history. |
| User accounts | One individual login per employee when an account is issued; admin can create, enable/disable and reset accounts. |
| Access control | Individual accounts; role and department attributes; Admin system-wide access. Employees are restricted to their own records by default. |
| Attendance | Present, Absent, Paid Leave and Half Day. Admin or an explicitly authorised role records/adjusts attendance. One record per employee per date. |
| Wage calculation | A non-posting salary/wage preview using attendance. Preserve the legacy daily-wage calculation described below. |
| QR codes | Generate, view, print and revoke an employee QR code. Payload contains an opaque random identifier only. |
| Contract | Keep a printable employment document capability, but do not publish legal wording until a company-approved template and terms are supplied. |

Attendance and wage preview are included only as basic functions within this Employee Management module. This does not approve a separate enterprise time-clock, shift, overtime, leave-accrual or statutory-payroll subsystem.

## 4. Wage calculation to preserve

The legacy `Salarycalculation.java` treats the employee's `salary` value as a **per-day wage**, despite the old form labelling it simply “Salary”. It calculates:

`daily wage × (Present days + Paid Leave days + 0.5 × Half Day count)`

Absent days contribute zero. The old view calculates from the first day of the current month through the current date. The new system should make the month selectable, default to the current month, and clearly label the result as a preview. It must not imply that the amount has been paid or posted to accounting.

Use decimal arithmetic (PostgreSQL `NUMERIC` / Java `BigDecimal`), not floating-point arithmetic. Preserve effective-dated wage changes so earlier attendance is calculated at the wage applicable on that date. No PF/ESI, tax, overtime, incentives, deductions, statutory payroll or payment transfer is included.

## 5. Employee information and privacy

Aadhaar was mandatory in the old app. It is excluded from the proposed basic profile because it is highly sensitive and is not necessary for the basic employee directory, attendance and daily-wage preview. Do not import, copy or log Aadhaar values. If the factory later establishes a genuine requirement, add a separately approved protected-data design with encryption, masking, narrowly restricted access and retention rules.

Phone and email should be optional where the factory's data-entry reality requires it; employee code and full name are mandatory. Department and designation are controlled/validated fields. Employee code is generated by the system and is never the primary database key.

## 6. Access-control starting point

- **ADMIN:** system-wide employee, account, attendance, wage-preview, QR and audit access.
- **EMPLOYEE:** authenticated access limited to their own profile and permitted self-service views. No access to other employees or account administration.
- Department assignment is stored with the employee record and is used as an authorisation boundary.
- More granular department-manager and CEO permissions remain open until the exact role/department matrix is approved. Do not assume that a department field alone grants access to every record in that department.
- Admin account bootstrap must be one-time and protected by a local environment secret. Never commit a default administrator password or secret.

## 7. Initial relational model and migration status

The user authorised the assistant to use engineering judgement to design and build this module from the reviewed original application. The initial relational model below is the implementation baseline and is represented by `apps/api/src/main/resources/db/migration/V1__employee_user_management.sql`. The migration is committed to the feature branch but remains disabled by default and has **not** been applied to the user's PostgreSQL 19 database. Flyway's current official compatibility list verifies PostgreSQL 18, not 19; test that combination before enabling migration or touching the user's database.

| Initial table | Responsibility |
|---|---|
| `departments` | The approved factory departments and stable department codes. |
| `roles` | Named access roles such as ADMIN and EMPLOYEE. |
| `permissions` | Named permissions enforced by the backend. |
| `role_permissions` | Role-to-permission mapping. |
| `employees` | Current employee profile and active/archived lifecycle state. |
| `employee_daily_rates` | Effective-dated daily wage, preserving historical calculation accuracy. |
| `user_accounts` | Individual login, password hash, employee link, role and enabled state. |
| `attendance_records` | Typed attendance date/status, one employee/date record, creator/updater. |
| `employee_qr_codes` | Opaque QR identifier, employee link, generation and revocation state. |
| `audit_events` | Actor, action, entity, timestamp, reason and before/after data. |

Important constraints in the initial design:
- UUID primary keys; a separate human-readable, generated employee code.
- Unique username; at most one employee login per employee; no shared employee accounts.
- Unique employee/date attendance record.
- Foreign keys preserve employee, attendance, wage and audit relationships.
- Archiving disables the linked employee login and revokes QR identifiers; restoring an employee does not automatically re-enable an account.
- Audit history is append-only from application workflows; no hard-delete endpoint for employees.
- Hibernate schema auto-creation stays disabled. Versioned Flyway migrations are the only intended schema-change mechanism; apply them only after Flyway/PostgreSQL 19 compatibility and a disposable-database migration test are verified.

## 8. Contract document handling

The original contract screen prints one static image. Its wording includes fixed work-hours, leave and monthly-salary clauses that do not match the legacy daily-wage calculation without further decisions. For the first implementation, keep the contract feature as a planned printable document capability, but block legal contract generation until the user supplies or approves the actual company template, employer entity name, salary basis and contract terms. A profile printout may be used as a non-legal employee summary, clearly labelled as such.

## 9. Implementation status and remaining sequence

### Implemented in the feature branch

- Spring Boot API project, environment-only database configuration and a local-only bind default.
- JPA domain/repository foundation for employee, department, account, roles, permissions, wage history, attendance, QR identifiers and audit events.
- Session authentication with CSRF, adaptive password hashing, forced first-password change, account-version session revocation, and a one-time environment-driven Admin bootstrap.
- Employee create/list/search/view/edit/archive/restore, individual account create/disable/reset, attendance record/correction/history, daily-wage preview, QR issue/read/revoke/resolve, audit history, department lookup and a basic Admin summary endpoint.
- V1 SQL migration script for the initial schema and seven factory departments; migrations remain disabled by default.
- CI workflow targeting Java 25 and wage-calculation unit tests.
- Added a disposable PostgreSQL 19 CI service and a Flyway migration integration test. The test verifies the server major version, applies V1, checks seeded data and key schema objects, then reruns Flyway to verify the migration is not duplicated.
- Added an Employee & User Management integration suite covering API permission boundaries, session invalidation on account disable/password reset, archive/restore side effects and retained attendance, database uniqueness enforcement, and transactional rollback. CI run #57 is validating this new suite.
- GitHub Actions run #54 passed against a fresh disposable PostgreSQL 19.0 service: V1 applied successfully; seven departments, two roles, eight permissions, eight Admin role-permission links, the employee-code sequence and active-QR unique index were verified; a second Flyway run reported no migration necessary. The combined suite passed all 6 tests (0 failures, 0 errors, 0 skipped).
- Flyway 12.11.0 logged a warning that PostgreSQL 19 is newer than the latest version Flyway has verified (18). Treat the result as successful project-level compatibility evidence, not vendor certification. The user's local database was not accessed; Flyway remains disabled by default.

### Still to implement or verify

1. Keep the PostgreSQL 19/Flyway support caveat documented and decide separately whether to enable migration on the user's local database. Do not change the local database or enable Flyway without explicit user approval.
2. Add integration tests for PostgreSQL constraints, transactions, security permissions, account disable/reset session revocation, archive/restore and attendance history.
3. Build the Flutter employee/admin screens, login/password-change flow, QR rendering/printing and printable profile view.
4. Supply/approve the legal employment-contract template before generating contracts.
5. Complete the security review, including login throttling, privileged remote MFA, session expiry policy and audit retention.

## 10. Acceptance checks

- Password hashes are stored; plaintext passwords never appear in responses or logs.
- An employee cannot list, view, edit or search another employee's private record.
- Admin can manage employee and account records with audit evidence.
- Employee archive preserves attendance and audit history; restore does not silently re-enable credentials.
- Duplicate attendance for the same employee/date is rejected.
- Attendance status is restricted to Present, Absent, Paid Leave or Half Day; future attendance is rejected.
- Wage preview counts Present = 1, Paid Leave = 1, Half Day = 0.5 and Absent = 0, using the effective daily rate for each date.
- QR payload contains no personal data and can be revoked.
- No contract legal wording is generated without the approved company template.
- All database access remains inside the Spring Boot backend; clients never connect directly to PostgreSQL.

## 11. Explicitly not in this first release

Biometric attendance, GPS/geofencing, shift rostering, overtime, leave balances and approval workflow, advanced payroll, PF/ESI/TDS, payslip disbursement, incentives, recruitment, performance management, training, HR analytics, chatbot and employee self-registration.
