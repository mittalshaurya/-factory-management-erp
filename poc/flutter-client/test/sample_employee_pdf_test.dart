import 'package:factory_employee_client_poc/sample_employee_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

void main() {
  test('builds a sample employee PDF with an opaque QR payload', () async {
    final bytes = await SampleEmployeePdf.build(PdfPageFormat.a4);

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(5)), startsWith('%PDF-'));
    expect(SampleEmployeePdf.qrPayload, 'POC-OPAQUE-QRCODE-PAYLOAD');
  });
}
