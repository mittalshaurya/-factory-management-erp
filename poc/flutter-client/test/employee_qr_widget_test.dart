import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  testWidgets('renders a visual QR from an opaque employee payload', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: QrImageView(
              data: 'opaque-test-employee-payload',
              version: QrVersions.auto,
              size: 220,
              gapless: true,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(QrImageView), findsOneWidget);
  });
}
