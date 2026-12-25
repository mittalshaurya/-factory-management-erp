# Factory ERP Flutter client POC

This is a disposable proof of concept only. It is not the production Flutter client and contains no real factory data, production API URL, credentials or signing material.

## Implemented client flows

The current POC now connects to the existing Spring Boot API and includes:

- Sign-in, CSRF bootstrap, secure session-cookie persistence, session restoration and sign-out.
- Forced first-login password change (minimum 14 characters in the client form; the API remains authoritative).
- Permission-aware home navigation and employee self-profile.
- Employee directory search, active/archived view, employee create/edit, effective-dated daily-wage input, archive and restore.
- Account administration for creating EMPLOYEE logins, enabling/disabling accounts and resetting passwords. The current API deliberately blocks creating additional ADMIN accounts, so the POC does not offer that choice.
- Employee QR issue, on-screen QR rendering, reissue, revoke and print. Scanned payloads are resolved through the API; the app does not treat a QR string as authorisation.
- Employee profile PDF generation in memory with the server-issued opaque QR payload.
- Separate Windows USB HID and Android camera scanner input paths.
- The existing encrypted SQLite smoke test, using only a synthetic verification row.

All client work remains under poc/flutter-client/. The production client application and production dependency set are untouched and remain unapproved.

## Language selection

The POC defaults to English and offers an in-app English/हिन्दी selector on the sign-in screen, forced-password-change screen, home navigation and Employee Management pages. Flutter's Material, Widgets and Cupertino components use the selected locale, and the POC translates the visible navigation, employee/account forms, validation prompts, attendance states, QR actions, scanner labels and dashboard copy.

The selected language is currently held in memory and resets to English when the POC process restarts. Employee-entered names/designations/departments and API-originated error messages remain as supplied data. The generated employee PDF still uses a default font without full Devanagari glyph support; Hindi PDF output is not verified.

## Employee Management module flows

The POC now covers the approved first-release Employee & User Management slice against the existing Spring Boot API:

- Employee directory, search, active/archived views, create, profile, edit, archive and restore.
- Individual employee accounts: create an EMPLOYEE login, enable/disable access and reset passwords. The current API intentionally does not expose Admin-account creation through this POC.
- Department and designation on employee records, with server-side permission enforcement.
- Employee QR issue/reissue/revoke, lookup and profile print.
- Attendance register by month, Present/Absent/Paid Leave/Half Day entry and audit-backed corrections; employees can view their own monthly history.
- Effective-dated daily-rate history and monthly wage preview using the server calculation. This preview is not payroll or payment processing.
- Admin summary: active/archived employees, enabled accounts and today's attendance counts.

The client navigation displays actions according to permissions returned by the signed-in account. Every API request remains authorised by Spring Security; hiding a screen is not a security boundary. Attendance uniqueness, permitted dates, employee status, wage-rate effective dates and correction audit records are enforced by the backend.

## Master Data POC screens (Phase 2)\n\nThe POC includes an Admin-only Master Data section with tabs for Units, Items and Storage Locations. It supports creating/updating/deactivating units and items, item-specific alternate-unit conversion factors, and hierarchical storage locations. Labels are available in English and Hindi. The app shows no preloaded factory records: units, item codes, specifications, conversions, locations and opening quantities must come from approved factory master-data setup. The backend requires `master:read`/`master:write`; hiding actions in the client is not a security boundary. Data is not available from a live factory server in this coding session; the API contract and UI are verified in CI. Master Data implementation details and endpoints are in `docs/handover/master-data-warehouse.md`.\n\n## Scanner direction

- **Windows:** external USB handheld 2D QR scanner, using USB HID keyboard-wedge mode. It sends the decoded value to the focused Flutter scan field. The intended suffix is Enter/CR after each scan; no global keystroke capture is used.
- **Android:** phone camera scanning through mobile_scanner. This is independent of the Windows USB input path.

The USB HID scanner code is implemented. **Physical scanner selection and testing are deliberately deferred**; no make/model has been chosen and no factory PC or physical scanner was used for this coding pass. The Android camera code is also not claimed to be physically verified.

## API connection and session handling

The sign-in screen accepts the API base URL. Windows defaults to the local development address http://127.0.0.1:8080; Android starts with an empty address because its host must be provided for the actual test network. Plain HTTP is accepted only for loopback development. A non-loopback factory-network address must use HTTPS.

The client follows the backend's existing session contract: fetch /api/auth/csrf, submit credentials to /api/auth/login with the CSRF header, then retain the session cookie. The session cookie and CSRF state are stored with flutter_secure_storage, not in SQLite, logs or preferences. The API address is configurable; no factory LAN address is embedded.

Client visibility is based on the permission codes returned by /api/auth/me, but the server remains the authority and checks each request. Clients communicate only with the Spring Boot API; they never connect directly to PostgreSQL.

## Requirements

- Flutter stable 3.50.3 (Dart 3.14.3).
- Windows: Visual Studio with the Desktop development with C++ workload.
- Android: Android SDK toolchain and an Android test phone.

## Prepare a generated platform project

Run from the repository root. The generated project is deliberately placed outside this source-only POC folder:

```powershell
python .\poc\flutter-client\scripts\prepare_poc.py "$env:TEMP\factory_employee_client_poc"
Set-Location "$env:TEMP\factory_employee_client_poc"
flutter pub get
flutter analyze
flutter test
```

To run on Windows:

```powershell
flutter config --enable-windows-desktop
flutter run -d windows
```

To run on a connected Android phone:

```powershell
flutter devices
flutter run -d <android-device-id>
```

The preparation script verifies Android camera permission and sets android:allowBackup="false". This POC uses a random SQLite encryption key kept outside the database in OS-backed secure storage; Android backup is disabled so a restored app-data backup cannot silently restore the database without its separately protected key.

## QR input and lookup

The Windows USB HID route uses a dedicated focused text field and Flutter's normal text-input handling. It does not capture global keystrokes or grant scanner input permission to perform actions. Android uses the phone camera. Both paths submit the scanned opaque string to the existing /api/qr/{payload} endpoint, and the POC displays the employee summary returned by the API. Unknown/revoked codes are reported as errors. The backend still enforces employee:read before returning a match.

No physical scanning test was performed or is being requested as part of this coding task.

## Employee PDF and QR printing

The sample PDF tool still creates a demonstration-only profile with fake values. The employee profile QR screen can also generate a real employee profile PDF in memory, using fields already returned by the secured API and the current opaque QR payload. The printing package opens the platform preview/print flow; the POC does not save generated PDF files to a user folder.

The PDF's default Helvetica fonts do not support all Unicode characters. Hindi PDF output remains unverified and requires an approved embedded Unicode font before production use. Physical printer discovery, page scaling, label stock and print quality are also unverified.

## Encrypted local storage smoke test

Choose **Check encrypted storage** to run a small local database verification. This proof uses:

- sqlite3 with the SQLite3MultipleCiphers build hook (source: sqlite3mc).
- flutter_secure_storage to generate and persist a random database key using platform secure storage.
- path_provider to store one POC database in the application's support directory.

The POC creates only one synthetic verification row. It checks the encryption cipher is present, the encrypted write/read works, and both a missing key and an incorrect key are rejected. The key is never displayed or written to the database or logs. If the database exists but the secure key is missing, the POC fails closed instead of generating a replacement key.

This is a smoke test, not a complete offline sync/outbox implementation, not a security certification and not an approval of the production encryption/database stack. The database uses direct SQLite calls only for this tiny proof; production persistence design, background isolation, migrations, key recovery/rotation, backup/export and threat review remain open.

## CI debug artifacts

The Flutter client POC workflow now runs source analysis, widget/POC tests, platform builds and artifact uploads on separate Windows and Android jobs. When successful, GitHub Actions stores two artifacts for **7 days**:

- factory-employee-client-poc-windows-debug: Windows debug runner folder (executable plus required runtime files).
- factory-employee-client-poc-android-debug: Android debug APK.

Open the latest Flutter client POC workflow run in the repository's Actions tab, then download the artifact from that run. These are unsigned/debug POC builds for testing only, not production installers or release-signed apps. Extract the Windows build folder intact before launching the executable; install the Android APK only on a test phone.

## Not yet verified

- Persistence of the selected English/Hindi language across app restarts; user-entered data and server-originated error text are intentionally not translated.

- Live sign-in and API round-trip against a running non-production instance of the Java backend.
- Actual Windows USB HID scanner, exact Enter/CR suffix and factory Windows keyboard layout.
- Android camera permission, scan behaviour and Android Keystore on the target phone.
- Physical printer discovery, scaling, margins, QR readability and Hindi/Unicode PDF output.
- Complete encrypted offline cache/outbox, idempotent replay, conflict handling, recovery and backup/restore.
- Windows/Android release signing, installers and upgrade/uninstall flows.
- Package licensing/security review and approval of production dependencies.

## Integrated module client consolidation

The current consolidated client is on `integration/full-erp`. It brings the existing employee/authentication client together with the Master Data, Warehouse, Quality, Purchase, Sales customer-directory, Admin, Production, Dispatch and Maintenance screens.

- Shared API client methods, response models and English/Hindi translations are consolidated across those modules.
- The home screen exposes module pages according to the permissions returned by the authenticated API account.
- Warehouse models remain in the dedicated `api/warehouse_models.dart` file.
- Quality includes the PDI and incoming kraft-paper source forms and report-printing support.
- Purchase includes suppliers, purchase orders and goods receipts.
- Sales includes Paras and Others customer-directory pages, versioned Sales Orders and Box Specifications, Dispatch Requests, customer delivery outcome/evidence capture, and Admin discrepancy disposition.
- Admin includes the bounded audit explorer and recent dashboard activity feed.

This is an integration proof of concept, not a production release. Automated Flutter tests, static analysis, Android build and Windows build are intentionally deferred until the CI credits reload. Do not treat the client consolidation as verified until those checks pass on the integrated branch.

The Quality module's **Pending inward** tab now lets users with `quality:inward:inspect` record an ACCEPT, HOLD or REJECT decision with inspection findings and accepted quantity. The Quality API records the inspection; Warehouse applies its own inward status and posts an idempotent stock movement for accepted quantity only. The existing `quality:read` queue remains read-only for users without the dedicated inspection permission.

## Sales customer delivery and order closure POC

The `feature/sales-delivery-confirmation` branch adds a Sales Orders dialog for customer delivery outcome, delivered quantity, customer confirmer, evidence reference and customer-side findings. It reads Dispatch shipment snapshots to display actual loaded quantity and only offers confirmation after factory exit is recorded. Dispatch transporter updates remain separate from Sales customer confirmation.

For partial deliveries and delivery discrepancies, the existing Admin-only Sales write permission exposes an Admin disposition dialog with disposition, quantity accounted for, reason and reviewed-evidence reference. The backend keeps each confirmation and resolution revision append-only and closes an order only after every active shipment has a customer outcome, discrepancies are dispositioned, and the full order quantity is accounted for.

Failed/refused deliveries require an Admin disposition and can be followed by a new Sales Dispatch Request for the remaining quantity; the order stays open until the replacement shipment is customer-confirmed or the remaining quantity is explicitly accounted for. Reported returns block closure and further dispatch until Warehouse receipt, independent Quality inspection and Admin disposition are complete. Only Quality-approved returned boxes receive a new available QR identity. Flutter API and widget test source has been added but not run. No V22 or V23 migration was applied to a local or factory database.


## Finished-box Quality and Maintenance client additions

The current `integration/full-erp` POC also includes:

- Quality Management **Finished boxes** tab: read pending/held Warehouse QR boxes, view prior per-box Quality decisions, and record APPROVED / HELD / REJECTED with mandatory inspection findings. Only the Quality Inspector permission exposes the decision controls.
- Warehouse finished-box batch receiving is checked against Production's recorded bundle output (25 boxes per bundle); the client still records only the Job Card reference, item and storage location.
- Maintenance Management navigation and screen: report breakdowns, assign active Maintenance technicians, start repair, record machine-test pass/fail, review spare-part movements and record spare parts physically used during an in-progress repair.
- Maintenance spare-part selection reads accepted reel availability through the Maintenance API. The assigned technician's issue is posted to the Warehouse immutable movement ledger; the client does not calculate or own stock.
- English and Hindi labels were added for both workflows.

These additions are source-only and unverified. Java and Flutter tests have been added but not run; no Flutter analyze, Windows/Android build, database migration or deployment has been performed. The current Maintenance reel selector includes accepted reels for all active items because Master Data has not yet approved a controlled spare-parts item category. Operator selection remains a data-quality gate.


## Customer return receipt and Quality disposition — V23, 2026-12-25

**Implementation branch:** `feature/sales-delivery-confirmation` (draft PR #18; based on `integration/full-erp`).

- Sales reports a customer return against a specific Sales Dispatch Request and its confirmed Dispatch shipment. The report records requested whole-box quantity, customer findings and optional evidence. Reporting a return after order closure reopens the Sales Order to DRAFT with a new immutable order version; an unresolved return blocks further Dispatch Requests and order closure.
- Warehouse receives original QR box codes only when each code has an immutable Warehouse ISSUE movement for the linked Dispatch shipment. A physical box can be linked to only one customer return. Receipts are recorded per box and remain PENDING_QUALITY until an independent Quality decision.
- Quality inspects returned receipts through its own append-only inspection record. APPROVED, HELD and REJECTED are separate outcomes. Warehouse posts an immutable `RETURN_IN` stock movement only for APPROVED; HELD/REJECTED add no available stock.
- Sales Admin resolves a fully received and Quality-inspected return as CREDIT or REDELIVER. CREDIT accounts the returned quantity commercially. REDELIVER requires every returned box to pass Quality and creates a follow-up Sales Dispatch Request for the returned quantity; the request ID is recorded in a second immutable resolution revision. Both outcomes are audited and append-only.
- The original dispatched finished-box QR and original ISSUE movement are never reactivated or rewritten. Quality-approved `RETURN_IN` increases the Warehouse item/location stock ledger and creates a new available finished-box QR linked to the return receipt; the original QR remains DISPATCHED and is never reactivated. Warehouse creates a fresh, uniquely identified returned-box QR and a return batch only after Quality approval; the original dispatched QR and ISSUE movement remain immutable. The new QR is eligible for ordinary Warehouse allocation and Dispatch.
- Added V23 migration, Sales-owned return lookup, Warehouse receipt/return-stock port and adapter, Quality return-inspection service/API, Sales report/resolution APIs, and English/Hindi POC tabs/dialogs for Sales, Warehouse and Quality. API/integration test source was added.
- Existing role grants were reused; no permissions or role matrix were broadened.
- Tests/builds have not been run because CI usage remains deferred. V23 has not been applied to a local or factory database. No deployment or merge occurred.

**Remaining verification gate:** run Flyway/PostgreSQL integration tests and Flutter analyze/widget tests when CI capacity is available; then validate that a Quality-approved return receives exactly one fresh QR and is eligible for the normal Warehouse allocation path.
