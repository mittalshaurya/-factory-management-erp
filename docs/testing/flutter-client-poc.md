# Flutter Windows + Android Client — Proof of Concept

**Status:** Disposable Flutter POC source added; CI run #4 passed the PDF/encrypted-storage checks on both jobs. Corrected run #7 passed the Windows job (4 tests + debug build); the Android step is still active. Workflow run #8 will split dependency, tests, build and artifact upload into separate steps. Physical hardware verification remains open. No production client project or dependencies have been added.  
**Purpose:** Close the client technology proof gate recorded in `apps/client/README.md` before generating the production Flutter application.  
**Platforms:** Windows x64 (Windows 10/11) and Android (supported versions to be confirmed against the factory's actual devices).  
**Research snapshot:** 2026-12-19. **Flutter baseline:** stable 3.50.3 / Dart 3.14.3 (released 2026-12-10).

## 1. Constraints that must remain true

- Flutter remains the approved installed-client framework for Windows and Android.
- Clients communicate only with the secured Spring Boot REST API; never connect directly to PostgreSQL.
- Factory users must continue normal LAN operations when the internet is down.
- A client-side outbox may queue only approved low-risk actions during a local server/LAN outage. Stock movement, allocation and approval actions must still be validated by the server and must never be silently replayed or overwritten.
- Keep the first proof limited to Employee & User Management support functions: sign-in/password change, employee lookup/profile, QR issue/read, printable employee/QR output and safe local session/cache handling. Do not add new ERP modules or attendance workflows during this gate.
- Do not store real employee records, passwords, tokens, certificates or production endpoints in the POC repository.

## 2. Current package research — candidates, not decisions

Package versions below are candidates observed during research. Resolve and lock exact compatible versions in the disposable POC, then record the actual `pubspec.lock` and build results. Package availability is not proof of hardware compatibility.

| Capability | Candidate(s) | Research finding | POC treatment |
|---|---|---|---|
| Android QR scanning | `mobile_scanner 7.5.1` | The package uses the phone camera and currently lists Android, iOS, macOS and web support; Windows is not supported. The POC uses Android camera capture only on Android. | Test camera permission handling, scan accuracy, focus/lighting, app pause/resume and repeated-code handling on the actual Android phone. |
| Windows QR scanning | External USB handheld scanner; USB HID keyboard-wedge mode is the POC candidate | The user selected an external USB handheld QR scanner for Windows. In HID keyboard mode, decoded characters are typed into the focused app control; Flutter `TextField` accepts hardware-keyboard input and exposes `onSubmitted`. No Windows camera scanner plugin is needed for this route. HID mode and the Enter/CR suffix remain subject to the actual scanner model/manual. | Test a dedicated focused scan field, Enter/CR suffix, text accuracy, focus retention, keyboard layout, unplug/reconnect and repeated scans on the actual Windows PC. |
| PDF and printing | `printing 6.0.0` + `pdf 3.14.0` | Current package listings support both Android and Windows. The source POC builds a synthetic profile PDF with an opaque QR and opens the platform print/preview UI. | CI validates PDF generation and compilation. Test the actual factory printer(s), printer discovery/selection, page size, scaling, margins, QR readability and repeat-print behaviour on both platforms. |
| Local relational storage | `sqlite3 3.9.3` (direct FFI for this tiny smoke test); `drift 2.36.0` remains a later candidate | The sqlite3 package lists Android and Windows native targets. This POC uses one synthetic verification row and does not implement an ERP cache or outbox. | Verify encrypted create/write/read, wrong-key rejection and unkeyed-read rejection. Assess Drift/transactions/migrations separately before production architecture decisions. |
| Database encryption | SQLite3MultipleCiphers through `sqlite3` build hooks; key via `flutter_secure_storage 11.2.0` | Drift's official guide documents `source: sqlite3mc`, `PRAGMA key` and a runtime `PRAGMA cipher` check. Secure storage supports Windows and Android platform-specific encrypted storage. The POC runs a direct sqlite3 smoke test, not a production persistence implementation. | Verify cipher availability, encrypted write/read, and rejection of missing/incorrect keys. Store a random key only in OS-backed secure storage. Review cipher licensing, key recovery/rotation and backups before production approval. |
| Windows packaging | Flutter Windows build + `msix 3.18.0` or a zipped distribution | Flutter documents MSIX and ZIP distribution; the `msix` package builds an installer from Flutter Windows output. | Test clean install, launch, update/upgrade, uninstall and re-install. Certificate/signing ownership is a later release decision; do not commit a real PFX or password. |
| Android packaging | Flutter release APK; app bundle only if a store distribution is chosen | Flutter documents APK and AAB; Play Store prefers AAB. | Initially test a signed release APK installed directly on a factory test phone. Do not assume Play Store distribution. |

### Current version/platform references

- Flutter 3.50 release overview (2026-11-11): https://flutter.dev/blog/whats-new-in-flutter-3-50
- Official Flutter SDK release manifest (stable 3.50.3 / Dart 3.14.3): https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json
- Flutter supported platforms: https://docs.flutter.dev/reference/supported-platforms
- `mobile_scanner 7.5.1` package and platform matrix: https://pub.dev/packages/mobile_scanner
- Flutter `TextField` hardware keyboard input: https://api.flutter.dev/flutter/material/TextField-class.html
- Flutter `TextField.onSubmitted`: https://api.flutter.dev/flutter/material/TextField/onSubmitted.html
- `printing 6.0.0`: https://pub.dev/packages/printing
- `pdf 3.14.0`: https://pub.dev/packages/pdf
- `sqlite3 3.9.3`: https://pub.dev/packages/sqlite3
- Drift encryption guidance / SQLite3MultipleCiphers hook: https://drift.simonbinder.eu/platforms/encryption/
- `flutter_secure_storage 11.2.0`: https://pub.dev/packages/flutter_secure_storage
- `path_provider 2.1.7`: https://pub.dev/packages/path_provider
- Flutter Windows build and distribution: https://docs.flutter.dev/platform-integration/windows/building
- `msix`: https://pub.dev/packages/msix
- Flutter Android release build: https://docs.flutter.dev/deployment/android

## 3. Current disposable POC implementation

The following source is committed under `poc/flutter-client/`, separate from the production client path:

- `UsbKeyboardWedgeScanner`: a dedicated Flutter text field that accepts keyboard-wedge payloads, submits on Enter/Done, trims whitespace, clears the field and retains focus. It does not capture global keystrokes.
- `AndroidCameraQrScanner`: an Android camera QR screen using `mobile_scanner 7.5.1`; the camera pauses after one accepted capture until the user chooses to scan again.
- `scripts/prepare_poc.py`: generates disposable Windows/Android runner scaffolding into a separate build folder, adds Android camera permission, disables Android Auto Backup for the POC and verifies the manifest settings.
- `SampleEmployeePdf`: creates a synthetic sample employee profile PDF with an opaque QR payload; the preview/print action uses the platform print UI and writes no sample file.
- `EncryptedStoragePoc`: creates a tiny encrypted SQLite verification database using SQLite3MultipleCiphers, keeps a random key in OS secure storage, and checks that reads without a key or with a wrong key are rejected. This is only a smoke test, not an offline cache/outbox.
- `.github/workflows/flutter-client-poc.yml`: tests the widgets and POC helpers, then builds a Windows debug app and Android debug APK using Flutter 3.50.3.

The scanner source was introduced in commit `ec09a18080ea25c4077fb9e75ee034124d47809c`. Flutter's official `TextField.onSubmitted` testing guidance states that `WidgetTester.sendKeyEvent(LogicalKeyboardKey.enter)` does not invoke `onSubmitted`, because the real desktop engine translates Enter into a text-input action first. A temporary run #6 test using raw key simulation failed for this test-harness reason; it was removed. The widget test correctly simulates `TextInputAction.done`; actual USB HID Enter/CR behaviour remains a physical Windows test. CI run [#3](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50462845131) passed the initial scanner widget tests and both platform debug builds. The PDF/print and encrypted-SQLite additions were made in commit `aa4aa92c778a81c8d920b7717a4f3346fc900456`. Flutter CI run [#4](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50464096901) completed successfully: both Windows and Android CI jobs passed 4 tests each and built their debug targets. The Windows job executed tests on Windows and confirmed SQLite3MultipleCiphers encrypted read/write plus rejection of missing/wrong keys. The Android job's Flutter tests run on the Linux runner before the APK build; this does not verify Android Keystore behaviour on a device. The PDF default Helvetica fonts reported no Unicode support; Hindi PDF output remains unverified. The Android manifest generator adds CAMERA permission and `android:allowBackup=false`. In corrected run [#7](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50465463774), the Windows job passed 4 tests and built the debug executable; the Android step is still active after project generation. Workflow run #8 splits dependency resolution, tests, platform build and artifact upload; successful builds will upload the Windows debug folder and Android debug APK for seven days. The CI runners do not have the user's physical USB scanner, target Android phone or factory printer attached.

## 3. POC activities and evidence

### A. Build and packaging baseline

- Generate a temporary Flutter 3.50.3 app outside the production client path using the committed preparation script.
- CI: run widget tests; build a Windows x64 debug app and an Android debug APK. Then verify release builds locally on the factory test PC/phone.
- Build a Windows MSIX candidate and perform install, launch, update and uninstall checks on a Windows test PC.
- Install the Android APK on a supported test phone and verify launch, upgrade and uninstall.
- Keep release signing credentials outside source control and CI logs.

**Evidence:** Flutter/Dart versions, resolved dependencies, build output, installer size, clean install/upgrade/uninstall notes and platform-specific errors.

### B. QR scanning and generation

- Generate an opaque test QR payload; it must not contain a name, phone, Aadhaar number, employee code or other personal data.
- Windows: test the external USB scanner in HID keyboard mode. Configure one Enter/CR suffix in accordance with its manual; verify the intended Windows keyboard layout, scan field focus, text accuracy, clearing and focus retention. A Tab suffix is not the expected POC configuration.
- Android: use the phone camera to scan printed and screen-displayed QRs at representative distances, angles and lighting; test camera permission and app pause/resume.
- Verify malformed, duplicate, revoked and unknown payload handling; the client should display a neutral error and must not treat a scanned string as authorisation.
- Verify camera permission denial, camera unavailable, app pause/resume and scanner disposal/reopen.

**Evidence:** Windows scanner make/model, HID mode and suffix configuration, keyboard layout, Windows PC/USB hub; Android phone/camera model, scan time samples, false reads/missed reads, error handling and memory/CPU observations.

### C. Printing

- [x] The source POC builds a synthetic A4 sample profile with an opaque QR payload and opens the platform print/preview UI.
- [ ] Windows and Android: preview, choose printer, print, reprint, cancel and recover from printer-unavailable state.
- [ ] Use both A4 output and the actual QR card/label stock where applicable.
- [ ] Confirm printed QR scans correctly after printing.

**Evidence:** CI validates sample PDF generation and platform compilation. Physical printer model/driver or Android print service, paper/label size, output photos, scaling/margin issues and scan results remain to be collected.

### D. Offline persistence and recovery

- [x] Windows CI native smoke test creates one synthetic encrypted SQLite verification row and verifies missing-key and wrong-key reads are rejected.
- [x] Android CI host test exercises the SQLite3MultipleCiphers smoke test and Android debug APK build succeeds; this test runs on Linux, not Android hardware.
- [ ] Verify Windows OS secure-storage key persistence on the Windows test PC, including app restart.
- [ ] Verify Android Keystore key creation/persistence on the actual Android phone, including app restart and backup/restore.
- [ ] Keep only the minimum session/cache data needed for the POC; do not persist sensitive employee fields unnecessarily.
- [ ] Simulate internet loss while the factory API remains reachable; normal LAN operations should continue.
- [ ] Simulate API/LAN unavailability; only explicitly whitelisted low-risk POC events may be queued locally.
- [ ] Restart the app/device, restore connectivity and replay events using stable idempotency IDs.
- [ ] Verify repeated replay does not duplicate an event. Verify version conflicts are surfaced for review and not resolved using last-write-wins.
- [ ] Confirm no stock movement, allocation, quality approval or other authoritative posting can be completed solely from an offline client.

**Evidence:** CI run #4 verified encrypted SQLite on the Windows runner; Android tests ran on Linux and do not prove Android Keystore runtime behaviour. Actual platform key persistence, offline/outbox behaviour, retry/backoff, duplicates, conflicts and recovery after forced app termination remain open.

### E. Security and usability

- Confirm login and forced password-change flow against a non-production test API.
- Store no credentials/tokens in preferences, logs, QR codes or local database in plaintext.
- Verify logout, token/session revocation, app restart, screen lock and session expiry behaviour.
- Verify English/Hindi labels render correctly on both platforms and the layout remains usable at the actual screen sizes.
- Review keyboard navigation and touch targets.

**Evidence:** test results, log review and known limitations.

## 4. Exit criteria

The proof is complete only when each item has evidence for both target platforms where applicable:

- [x] CI widget tests (2/2 on each platform), Windows debug build and Android debug APK build succeeded in run #3 on Flutter 3.50.3.
- [ ] Windows release build and Android release APK build succeed on the chosen Flutter stable SDK.
- [ ] Windows installer can be installed, launched, upgraded and removed on a test PC.
- [ ] Android release APK can be installed, launched, upgraded and removed on a test phone.
- [ ] The selected external USB handheld scanner works reliably on the Windows PC in the tested HID configuration.
- [ ] Android camera scanning works reliably on the target phone.
- [ ] QR generation and validation behaviour work with opaque test payloads.
- [ ] The required printer(s) produce correctly scaled output; the resulting QR remains scannable.
- [ ] The encrypted SQLite smoke test passes on both platform runners and then on the actual Windows/Android devices; the key is stored outside the database in OS-backed secure storage.
- [ ] Offline/reconnect test passes with idempotent replay and visible conflict handling.
- [ ] No prohibited stock/approval actions are accepted from a disconnected client.
- [ ] Login, forced password change, logout and session invalidation work against the test API.
- [ ] English/Hindi and basic accessibility checks are acceptable.
- [ ] Dependency versions, package licences, known limitations, build evidence and selected recommendations are recorded.
- [ ] Hindi PDF output uses an approved embedded Unicode font and prints correctly (default Helvetica in the current POC does not support Unicode).

## 5. Decisions deliberately left open

- Windows scanner device: external USB handheld scanner is selected. Confirm the actual model supports USB HID keyboard mode and can append Enter/CR; the model and exact configuration remain open.
- Android scanner package: `mobile_scanner 7.5.1` is the current POC implementation; retain as a production candidate only after on-device testing.
- Local encrypted database cipher: SQLite3MultipleCiphers versus SQLCipher build, after licence/security review.
- Printer models and label stock: verify actual hardware before selecting the production printing path.
- App update/distribution method, certificate ownership and signing: defer until the packaging proof and internal distribution plan are agreed.
- UI state-management/router package: defer until the POC establishes the minimum production app structure.

## 6. Next handoff

Collect the actual Windows USB scanner and printer models, run the disposable Flutter POC on a Windows test PC and an Android phone, record the evidence above, then choose production packages and generate the production client scaffold. No production Flutter application or production dependency has been approved by this document.
