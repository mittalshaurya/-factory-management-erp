# Installed client

Reserved for the installed Flutter Windows and Android client.

**Current gate:** Do not create the production Flutter project or add production client dependencies until the Windows/Android proof of concept passes QR scanning, printing, encrypted local storage, offline recovery and installer checks on representative hardware.

See [Flutter Windows + Android Client — Proof of Concept](../../docs/testing/flutter-client-poc.md) for the current package research, candidate options, test plan and exit checklist. The packages named there are candidates, not approved implementation decisions.

A separate source-only Flutter scanner POC now exists at `poc/flutter-client/`. It uses a Windows USB HID keyboard-wedge input field and Android camera scanning. Corrected Flutter 3.50.3 CI run #3 passed both platform widget-test suites (2 tests each), the Windows debug build and the Android debug APK build. This does not constitute a production Flutter application or approval of production dependencies. Physical USB scanner, phone camera, printer, encrypted offline cache, and install/upgrade checks remain open.
