# Flutter Windows + Android Client — Proof of Concept

**Status:** Planned; no Flutter project or production client dependencies have been added yet.  
**Purpose:** Close the client technology proof gate recorded in `apps/client/README.md` before generating the production Flutter application.  
**Platforms:** Windows x64 (Windows 10/11) and Android (supported versions to be confirmed against the factory's actual devices).  
**Research snapshot:** 2026-12-19.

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
| Android QR scanning | `mobile_scanner 7.5.1`; `flutter_zxing 4.2.0` | `mobile_scanner` lists Android support but not Windows. `flutter_zxing` lists camera scanning on Android and desktop using `camera_desktop`; its current release requires Flutter 3.41 or newer. | Compare scan accuracy, start/stop lifecycle, camera permissions, repeated-code handling and reliability on the actual Android phone. |
| Windows QR scanning | `flutter_zxing 4.2.0 + camera_desktop`; `windows_qr_scanner 1.0.1` | `mobile_scanner` does not list Windows. `windows_qr_scanner` is Windows-only and documents periodic still-image capture, recommending an interval of at least 500 ms because the underlying Windows camera plugin does not stream frames. | Test on the target Windows PC/webcam. Treat the Windows-only package as a candidate requiring extra review; do not adopt only because its listing says production-ready. |
| PDF and printing | `printing 6.0.0` + `pdf` | Package lists both Android and Windows support for PDF preview/printing. | Print an employee summary and QR sheet/card. Test the actual factory printer(s), printer discovery/selection, page size, scaling, margins and repeat-print behaviour. |
| Local relational storage | `drift 2.36.0` + `sqlite3` | Drift documents Windows and Android support, transactions and schema migrations. | Test a minimal local cache and a bounded outbox with idempotency keys; verify restart/recovery and duplicate suppression. |
| Database encryption | SQLite3MultipleCiphers through `sqlite3` build hooks; secret key via `flutter_secure_storage 11.2.0` | Drift's current encryption guide recommends the FFI-based encrypted `NativeDatabase` path; `sqlite3` build hooks can select `sqlite3mc`. The old `sqlcipher_flutter_libs` package is obsolete for sqlite3 3.x. | Verify encryption is actually active at runtime, the DB cannot be read without the key, and key recovery/rotation is designed. Store the key in OS-backed secure storage, never in the database or source. Review the cipher library's licence before approval. |
| Windows packaging | Flutter Windows build + `msix 3.18.0` or a zipped distribution | Flutter documents MSIX and ZIP distribution; the `msix` package builds an installer from Flutter Windows output. | Test clean install, launch, update/upgrade, uninstall and re-install. Certificate/signing ownership is a later release decision; do not commit a real PFX or password. |
| Android packaging | Flutter release APK; app bundle only if a store distribution is chosen | Flutter documents APK and AAB; Play Store prefers AAB. | Initially test a signed release APK installed directly on a factory test phone. Do not assume Play Store distribution. |

### Current version/platform references

- Flutter 3.50 stable release (2026-11-11): https://flutter.dev/blog/whats-new-in-flutter-3-50
- Flutter supported platforms: https://docs.flutter.dev/reference/supported-platforms
- `mobile_scanner`: https://pub.dev/packages/mobile_scanner
- `flutter_zxing`: https://pub.dev/packages/flutter_zxing
- `camera_desktop`: https://pub.dev/packages/camera_desktop
- `windows_qr_scanner`: https://pub.dev/packages/windows_qr_scanner
- `printing`: https://pub.dev/packages/printing
- `drift`: https://pub.dev/packages/drift
- Drift encryption: https://drift.simonbinder.eu/platforms/encryption/
- sqlite3 build-hook options: https://pub.dev/documentation/sqlite3/latest/topics/hook-topic.html
- `flutter_secure_storage`: https://pub.dev/packages/flutter_secure_storage
- Flutter Windows build and distribution: https://docs.flutter.dev/platform-integration/windows/building
- `msix`: https://pub.dev/packages/msix
- Flutter Android release build: https://docs.flutter.dev/deployment/android

## 3. POC activities and evidence

### A. Build and packaging baseline

- Generate a temporary Flutter 3.50 app outside the production client path.
- Confirm a Windows x64 release build and an Android release APK build.
- Build a Windows MSIX candidate and perform install, launch, update and uninstall checks on a Windows test PC.
- Install the Android APK on a supported test phone and verify launch, upgrade and uninstall.
- Keep release signing credentials outside source control and CI logs.

**Evidence:** Flutter/Dart versions, resolved dependencies, build output, installer size, clean install/upgrade/uninstall notes and platform-specific errors.

### B. QR scanning and generation

- Generate an opaque test QR payload; it must not contain a name, phone, Aadhaar number, employee code or other personal data.
- Android: scan printed and screen-displayed QRs at representative distances, angles and lighting.
- Windows: test the candidate webcam scanner against printed and screen-displayed QRs; compare with a standard USB keyboard-wedge QR scanner if one is used at the plant.
- Verify malformed, duplicate, revoked and unknown payload handling; the client should display a neutral error and must not treat a scanned string as authorisation.
- Verify camera permission denial, camera unavailable, app pause/resume and scanner disposal/reopen.

**Evidence:** device/camera models, scanner package/version, scan time samples, false reads/missed reads, error handling and memory/CPU observations.

### C. Printing

- Create a deterministic test PDF containing a non-sensitive sample employee summary and opaque QR.
- Windows and Android: preview, choose printer, print, reprint, cancel and recover from printer-unavailable state.
- Use both A4 output and the actual QR card/label stock where applicable.
- Confirm printed QR scans correctly after printing.

**Evidence:** printer make/model/driver or Android print service, paper/label size, screenshots/photos of test output, scaling/margin issues and scan results.

### D. Offline persistence and recovery

- Keep only the minimum session/cache data needed for the POC; do not persist sensitive employee fields unnecessarily.
- Verify encrypted database creation on Windows and Android. Query the cipher pragma at runtime and confirm that an invalid/missing key cannot read the database.
- Store the database key only in OS-backed secure storage.
- Simulate internet loss while the factory API remains reachable; normal LAN operations should continue.
- Simulate API/LAN unavailability; only explicitly whitelisted low-risk POC events may be queued locally.
- Restart the app/device, restore connectivity and replay events using stable idempotency IDs.
- Verify repeated replay does not duplicate an event. Verify version conflicts are surfaced for review and not resolved using last-write-wins.
- Confirm no stock movement, allocation, quality approval or other authoritative posting can be completed solely from an offline client.

**Evidence:** encryption check, key storage behaviour, queued-event states, retry/backoff behaviour, duplicate test, conflict log and recovery after forced app termination.

### E. Security and usability

- Confirm login and forced password-change flow against a non-production test API.
- Store no credentials/tokens in preferences, logs, QR codes or local database in plaintext.
- Verify logout, token/session revocation, app restart, screen lock and session expiry behaviour.
- Verify English/Hindi labels render correctly on both platforms and the layout remains usable at the actual screen sizes.
- Review keyboard navigation and touch targets.

**Evidence:** test results, log review and known limitations.

## 4. Exit criteria

The proof is complete only when each item has evidence for both target platforms where applicable:

- [ ] Windows release build and Android release APK build succeed on the chosen Flutter stable SDK.
- [ ] Windows installer can be installed, launched, upgraded and removed on a test PC.
- [ ] Android release APK can be installed, launched, upgraded and removed on a test phone.
- [ ] QR scanning and QR generation work reliably using the chosen hardware/package combination.
- [ ] The required printer(s) produce correctly scaled output; the resulting QR remains scannable.
- [ ] Encrypted local storage is positively verified, and the encryption key is stored outside the database in OS-backed secure storage.
- [ ] Offline/reconnect test passes with idempotent replay and visible conflict handling.
- [ ] No prohibited stock/approval actions are accepted from a disconnected client.
- [ ] Login, forced password change, logout and session invalidation work against the test API.
- [ ] English/Hindi and basic accessibility checks are acceptable.
- [ ] Dependency versions, package licences, known limitations, build evidence and selected recommendations are recorded.

## 5. Decisions deliberately left open

- Android scanner package: compare `mobile_scanner` and `flutter_zxing`.
- Windows scanner: webcam camera pipeline versus USB keyboard-wedge scanner; compare `flutter_zxing + camera_desktop` and `windows_qr_scanner`.
- Local encrypted database cipher: SQLite3MultipleCiphers versus SQLCipher build, after licence/security review.
- Printer models and label stock: verify actual hardware before selecting the production printing path.
- App update/distribution method, certificate ownership and signing: defer until the packaging proof and internal distribution plan are agreed.
- UI state-management/router package: defer until the POC establishes the minimum production app structure.

## 6. Next handoff

Collect the actual Windows scanning hardware and printer models, run the disposable Flutter POC on a Windows test PC and an Android phone, record the evidence above, then choose packages and generate the production client scaffold. No production Flutter application or production dependency has been approved by this document.
