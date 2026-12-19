# Factory ERP Flutter client POC

This is a disposable proof of concept only. It is not the production Flutter client and contains no real factory data, production API URL, credentials or signing material.

## Confirmed scanner direction

- **Windows:** external USB handheld scanner configured as a USB HID keyboard-wedge device. It types the decoded value into the focused Flutter text field. Configure the scanner to append Enter/CR after each scan; do not use Tab as the suffix. A Windows camera/scanner plugin is not required for this input path.
- **Android:** phone camera scanning through `mobile_scanner`. This is a separate path from the Windows USB scanner.

The exact scanner make/model, USB HID configuration barcode, suffix setup and Windows keyboard layout must be checked against the device's manufacturer manual and then verified on the actual factory PC.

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

## Windows USB scanner test

1. Connect the scanner directly or through the intended USB hub.
2. Configure USB HID Keyboard mode according to the scanner's manufacturer manual.
3. Configure one Enter/CR suffix after the decoded value. Keep the Windows input language/layout consistent with the scanner's configured keyboard layout.
4. Launch the POC and click the **Scan a QR code** field.
5. Scan the same harmless test QR at least 20 times, then scan QRs with mixed-case letters, digits and punctuation.
6. Confirm each scan creates one entry, the field clears, and focus remains in the scan field.
7. Click elsewhere and scan again; confirm the scanner only types into the focused control. Click the scan field to restore focus.
8. Test an empty/invalid QR, unplug/reconnect, and scanner sleep/wake behaviour.

A HID keyboard-wedge scanner behaves as a keyboard. The POC intentionally uses Flutter's normal hardware-keyboard text input; it does not capture global keystrokes or grant scanner input permission to perform actions. A scanned value must still be validated by the backend before it is treated as an employee, reel, box, batch or authorisation.

## Android camera test

1. Install/run the POC on the actual Android phone.
2. Grant camera permission and scan printed and screen-displayed QR codes at representative distances and lighting.
3. Confirm one capture is reported, then press **Scan another QR code** to resume.
4. Test permission denial, camera unavailable, app pause/resume and an unrecognised payload.

## Automated checks

The Flutter widget tests simulate the input field's completed action and verify that a payload is trimmed, delivered once, cleared and kept focused. GitHub Actions additionally builds the Android debug APK and Windows debug app using Flutter 3.50.3.

Automated tests cannot prove that a physical scanner, Windows USB port, camera or factory printer works. Complete the physical tests above before approving a production client dependency set.

## Sample PDF and QR printing

Choose **Preview / print sample** to open a sample-only employee profile PDF with an opaque QR payload. It contains demonstration labels and fake values only. The PDF is generated in memory; this POC does not write sample PDFs or employee data to a user folder. Print it to a physical printer only during the hardware test and confirm the QR remains scannable.

The `pdf` and `printing` packages are POC candidates. The CI build only verifies compilation; it does not prove printer discovery, margins, scaling, paper/label selection or physical QR readability.

## Encrypted local storage smoke test

Choose **Check encrypted storage** to run a small local database verification. This proof uses:

- `sqlite3` with the SQLite3MultipleCiphers build hook (`source: sqlite3mc`).
- `flutter_secure_storage` to generate and persist a random database key using platform secure storage.
- `path_provider` to store one POC database in the application's support directory.

The POC creates only one synthetic verification row. It checks the encryption cipher is present, the encrypted write/read works, and both a missing key and an incorrect key are rejected. The key is never displayed or written to the database or logs. If the database exists but the secure key is missing, the POC fails closed instead of generating a replacement key.

This is a smoke test, not a complete offline sync/outbox implementation, not a security certification and not an approval of the production encryption/database stack. The database uses direct SQLite calls only for this tiny proof; production persistence design, background isolation, migrations, key recovery/rotation, backup/export and threat review remain open. Remove the POC app data after physical testing.

## Sample PDF and QR printing

Choose **Preview / print sample** to open a sample-only employee profile PDF with an opaque QR payload. It contains demonstration labels and fake values only. The PDF is generated in memory; this POC does not write sample PDFs or employee data to a user folder. Print it to a physical printer only during the hardware test and confirm the QR remains scannable.

The `pdf` and `printing` packages are POC candidates. The CI build verifies PDF generation and platform compilation; it does not prove printer discovery, margins, scaling, paper/label selection or physical QR readability.

## Encrypted local storage smoke test

Choose **Check encrypted storage** to run a small local database verification. This proof uses:

- `sqlite3` with the SQLite3MultipleCiphers build hook (`source: sqlite3mc`).
- `flutter_secure_storage` to generate and persist a random database key using platform secure storage.
- `path_provider` to store one POC database in the application's support directory.

The POC creates only one synthetic verification row. It checks the encryption cipher is present, the encrypted write/read works, and both a missing key and an incorrect key are rejected. The key is never displayed or written to the database or logs. If the database exists but the secure key is missing, the POC fails closed instead of generating a replacement key.

This is a smoke test, not a complete offline sync/outbox implementation, not a security certification and not an approval of the production encryption/database stack. The database uses direct SQLite calls only for this tiny proof; production persistence design, background isolation, migrations, key recovery/rotation, backup/export and threat review remain open. Remove the POC app data after physical testing.
