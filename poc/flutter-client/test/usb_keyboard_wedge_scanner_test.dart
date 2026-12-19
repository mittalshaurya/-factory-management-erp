import 'package:factory_employee_client_poc/usb_keyboard_wedge_scanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UsbKeyboardWedgeScanner', () {
    testWidgets('submits a scanner payload and clears the input', (
      WidgetTester tester,
    ) async {
      final List<String> received = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UsbKeyboardWedgeScanner(onScan: received.add),
          ),
        ),
      );
      await tester.pump();

      final Finder input = find.byKey(const Key('usbScanInput'));
      expect(input, findsOneWidget);

      await tester.enterText(input, '  ERP-QR-000123  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(received, <String>['ERP-QR-000123']);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
    });

    testWidgets('submits when the USB scanner sends a physical Enter key', (
      WidgetTester tester,
    ) async {
      final List<String> received = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UsbKeyboardWedgeScanner(onScan: received.add),
          ),
        ),
      );
      await tester.pump();

      final Finder input = find.byKey(const Key('usbScanInput'));
      await tester.enterText(input, 'USB-HID-QR-000456');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(received, <String>['USB-HID-QR-000456']);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
    });

    testWidgets('ignores an empty scanner submission', (
      WidgetTester tester,
    ) async {
      final List<String> received = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UsbKeyboardWedgeScanner(onScan: received.add),
          ),
        ),
      );
      await tester.pump();

      final Finder input = find.byKey(const Key('usbScanInput'));
      await tester.enterText(input, '   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(received, isEmpty);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    });
  });
}
