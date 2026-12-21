# Employee Management module — engineering handover

**Project:** Factory Management Software / Factory ERP  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Branch:** `feature/employee-user-management-java`  
**Client delivery area:** `poc/flutter-client/` — disposable Flutter proof of concept, not the production client.  
**Requirements source:** [Factory Management Software — Requirements & Decisions](https://app.notion.com/p/4300e3530bda81fc8351df687153e3aa)  
**Workflow skill:** [Factory ERP Development Workflow](https://app.notion.com/p/4300e3530bda815ebdf3fe3e67d5822f)

## Purpose and approved scope

This handover covers the approved **Employee & User Management first release**. Continue through all the approved subfeatures without asking the user for approval between them.

Included:
- Employee create, list, search, view, edit, archive and restore.
- Individual employee login accounts; Admin can create EMPLOYEE accounts, enable/disable accounts and reset passwords.
- Role and department attributes, with server-side permission checks.
- Attendance statuses: Present, Absent, Paid Leave and Half Day; monthly register, employee self-history and correction.
- Effective-dated daily-rate history and attendance-based monthly wage preview.
- Employee QR issue, on-screen QR rendering, view/reprint, reissue, revoke and resolve using an opaque payload.
- Employee profile PDF and QR print flow.
- Admin summary: active/archived employees, enabled accounts and today's attendance.

Explicit exclusions remain: statutory/advanced payroll, payment processing, incentives, biometric/GPS attendance, shifts/overtime, complex leave management, Aadhaar, HR analytics and the legacy chatbot shortcut. Do not expand scope silently.

## Repository and architecture boundaries

- Backend: Java 25 / Spring Boot 4.2.0 in `apps/api/`.
- Flutter proof of concept only in `poc/flutter-client/`.
- Existing production client `apps/client/` remains untouched.
- Client communicates with the secured backend API and never connects directly to PostgreSQL.
- Session and CSRF state use `flutter_secure_storage`; passwords are never persisted.
- HTTP is allowed only for loopback development. Non-loopback API addresses require HTTPS.
- Flyway V1 is prepared in the repository but remains disabled by default. It has not been applied to the user's local PostgreSQL database. Do not enable or run it locally without explicit approval.
- Physical QR scanner testing was deliberately skipped at the user's instruction. Do not claim physical hardware was tested.

## Existing backend API contracts

| Capability | API contract | Permission / guard |
| --- | --- | --- |
| Employee list/search | `GET /api/employees?archived={bool}&q={query}` | `employee:read` |
| Employee self/profile | `GET /api/employees/me` | Authenticated linked employee |
| Employee detail | `GET /api/employees/{id}` | `employee:read` |
| Employee create/edit | `POST /api/employees`, `PUT /api/employees/{id}` | `employee:write` |
| Archive/restore | `POST /api/employees/{id}/archive`, `POST /api/employees/{id}/restore` | `employee:write` |
| Daily-rate history | `GET /api/employees/{id}/daily-rates` | `employee:read` |
| Accounts | `GET/POST /api/accounts`, `PATCH /api/accounts/{id}/enabled`, `POST /api/accounts/{id}/reset-password` | `accounts:manage` |
| Employee QR | `POST/GET/DELETE /api/employees/{id}/qr` | `qr:manage` |
| Resolve QR | `GET /api/qr/{opaquePayload}` | `employee:read` |
| Attendance register | `GET /api/attendance?month=yyyy-MM` | `attendance:read` |
| Own attendance | `GET /api/attendance/me?month=yyyy-MM` | Authenticated linked employee |
| Record/correct attendance | `POST /api/attendance`, `PUT /api/attendance/{id}` | `attendance:write` |
| Wage preview | `GET /api/wages/preview?employeeId={uuid}&month=yyyy-MM` | `wage:preview` |
| Admin dashboard | `GET /api/admin/dashboard/summary` | `employee:read` |

The server remains authoritative. Attendance creation rejects future dates, dates before joining, inactive employees and duplicate attendance for the same employee/date. Corrections update the existing record and are audit-recorded. Attendance status enum strings are exactly `PRESENT`, `ABSENT`, `PAID_LEAVE` and `HALF_DAY`.

## Flutter implementation map

- `lib/api/erp_models.dart` — account, employee, department, QR, attendance, wage-rate history, wage-preview and dashboard models.
- `lib/api/erp_api_client.dart` — CSRF/session handling and API client methods.
- `lib/screens/home_page.dart` — permission-aware Employee Management navigation.
- `lib/screens/employee_pages.dart` — directory, employee profile, archive/restore, wage-rate history and wage-preview shortcut.
- `lib/screens/admin_pages.dart` — employee create/edit and account administration.
- `lib/screens/employee_qr_page.dart` — QR issue/reissue/revoke and PDF print.
- `lib/screens/attendance_pages.dart` — monthly attendance register, record/correct dialog, employee history and wage preview.
- `lib/screens/admin_dashboard_page.dart` — Admin summary.
- `lib/screens/scanner_tools_page.dart` — Windows HID and Android camera code paths; hardware verification intentionally not in scope.
- `test/` — model/API/session/SQLite/PDF/scanner-widget automated tests, including attendance/wage API contract tests and locale-controller/translation tests.
- `lib/app_localization.dart` — app locale controller, inherited scope, language menu and English/Hindi fixed-copy translations.

All paths above are relative to `poc/flutter-client/` unless stated otherwise.

## English/Hindi interface

The Flutter POC defaults to English and offers an in-app English/हिन्दी selector from the sign-in, forced-password-change, home and Employee Management screens. The locale uses Flutter's Material, Widgets and Cupertino localization delegates. The Employee Management interface has Hindi translations for navigation, employee records/forms, account actions/validation, attendance statuses and date controls, wage preview, QR actions, scanner labels and Admin summary.

The selected locale is currently in-memory only and returns to English after the POC process restarts. Employee-entered names, departments and designations, and API-originated errors, are preserved as supplied data. The PDF implementation still uses a default font without full Devanagari glyph coverage; Hindi PDF output is not verified.

## Business rules to preserve

### Daily-wage preview

The legacy “Salary” value is a daily wage. The formula is:

`daily wage × (Present days + Paid Leave days + 0.5 × Half Day count)`

Absent days contribute zero. Backend calculations use Java `BigDecimal` and effective-dated rates; a rate change must not rewrite earlier month calculations. The Flutter page is a preview only; it does not process payroll, payments or statutory deductions.

### Employee archive and restore

Archiving retains employee/history records; the backend disables the linked login and revokes active QR codes. Restoring the employee profile does not automatically re-enable the account or revive an old QR code. These are managed separately.

### Account access

The POC creates only `EMPLOYEE` accounts because the API intentionally disallows creating additional Admin accounts through this endpoint. Account disable/reset invalidates existing sessions; first login/after reset forces a password change. Never save or log passwords.

## Verification status

The latest branch head is `7f374200faa262ad8c46b185b00a94e896a1ca3f` (`test(employee): import localization delegates in widget test`).

- Employee API/backend CI run [50643970628](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50643970628) — completed successfully.
- Flutter POC CI run [50643970624](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50643970624) — completed successfully.
- Android job: Flutter dependency resolution, source analysis, widget/POC tests, Android debug APK build and artifact upload all succeeded.
- Windows job: Flutter dependency resolution, source analysis, widget/POC tests, Windows debug build and artifact upload all succeeded.
- The bilingual locale tests include default-English behavior, supported-language switching/fallback and a widget test that switches the visible Employee directory label to Hindi.
- Uploaded debug artifacts: `factory-employee-client-poc-windows-debug` and `factory-employee-client-poc-android-debug`. Both were present and unexpired when checked on 2026-12-21; GitHub reports expiry on 2026-12-27.
- Verification applies to the disposable Flutter POC and CI environment only. It does not establish a production installer, signed release, live factory deployment or hardware validation.

Physical QR scanner testing is intentionally excluded; the user explicitly asked to do coding only.

## Known limitations and follow-up

- Flutter remains a POC; production Flutter adoption/dependencies have not been approved.
- The approved English/Hindi interface requirement is implemented for the visible Employee Management POC screens. Persisting the selected locale across restarts and translating API-originated errors/user-entered data are not implemented; Hindi PDF output remains unverified.
- Complete offline cache/outbox and conflict-resolution are not implemented. The app can call a local factory API during an internet outage if the local server and LAN remain available. Do not invent device-side sync rules while requirements remain open.
- Hindi/Unicode PDF output is unverified; the default PDF font does not cover all Unicode. An approved embedded font is needed.
- A legal employment-contract PDF cannot be finalised until the company-approved template and terms are supplied.
- Physical printer setup, target Android camera, QR scanner model and physical USB scanner have not been tested in this coding task.
- Live API round-trip against the user's running instance and production deployment are not claimed.

## Next-session handover procedure

1. Read the Agent Operating Guide (version 0.0.7), enabled Notion skills and Factory ERP Development Workflow Skill.
2. Fetch the canonical Requirements & Decisions page. Its newest dated section supersedes older broad summaries.
3. Fetch the latest head of `feature/employee-user-management-java` and inspect this handover plus `poc/flutter-client/README.md`.
4. Check CI runs for the latest branch commit. Run/build only what can be verified; do not test a physical QR scanner.
5. Continue the approved Employee Management scope and complete remaining requirements without re-asking permission for every subfeature. Ask one focused question only if a genuine unresolved requirement blocks safe implementation.
6. Keep code/tests/README/handover files in GitHub; record durable status and decisions in the existing canonical Notion page. Never save credentials, signing keys, passwords or full chat transcripts.
7. Do not touch `apps/client/`, apply Flyway to the user's local database, enable local migration by default, or claim production readiness.

