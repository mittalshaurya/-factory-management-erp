import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'api/erp_models.dart';

/// A harmless demonstration PDF. It contains no real employee details or IDs.
class SampleEmployeePdf {
  SampleEmployeePdf._();

  static const String qrPayload = 'POC-OPAQUE-QRCODE-PAYLOAD';

  static Future<Uint8List> build(PdfPageFormat pageFormat) async {
    final pw.Document document = pw.Document();

    document.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'FACTORY ERP - SAMPLE EMPLOYEE PROFILE',
                style: pw.TextStyle(
                  fontSize: 17,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                'PROOF OF CONCEPT ONLY - NOT A FACTORY RECORD',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Divider(height: 28),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: <pw.Widget>[
                        _field('Name', 'Sample Employee'),
                        _field('Employee code', 'POC-0001'),
                        _field('Department', 'Demonstration only'),
                        _field('Designation', 'Test Operator'),
                        _field('Joining date', '01 Jan 2026'),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey500),
                    ),
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: qrPayload,
                      width: 116,
                      height: 116,
                      drawText: false,
                    ),
                  ),
                ],
              ),
              pw.Spacer(),
              pw.Divider(),
              pw.Text(
                'The QR value is a non-personal sample payload. A scanned value '
                'must be resolved and authorised by the backend.',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          );
        },
      ),
    );

    return document.save();
  }

  /// Builds a printable employee profile with the opaque server-issued QR.
  /// The generated PDF is returned in memory and is not saved by this POC.
  static Future<Uint8List> buildEmployee(
    PdfPageFormat pageFormat,
    EmployeeProfile employee,
    String qrPayload,
  ) async {
    final pw.Document document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Text('FACTORY ERP - EMPLOYEE PROFILE',
              style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Text('EMPLOYEE DOCUMENT - GENERATED FROM THE ERP',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.Divider(height: 28),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: <pw.Widget>[
                      _field('Name', employee.fullName),
                      _field('Employee code', employee.employeeCode),
                      _field('Department', employee.departmentName),
                      _field('Designation', employee.designation),
                      _field('Joining date', _formatDate(employee.joiningDate)),
                      _field('Phone', employee.phone ?? 'Not provided'),
                      _field('Email', employee.email ?? 'Not provided'),
                      _field('Employment status', employee.employmentStatus),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey500)),
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: qrPayload,
                    width: 116,
                    height: 116,
                    drawText: false,
                  ),
                ),
              ],
            ),
            pw.Spacer(),
            pw.Divider(),
            pw.Text(
              'This QR contains an opaque identifier only. Record access is checked by the factory ERP API.',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
    );
    return document.save();
  }

  static String _formatDate(DateTime value) =>
      value.day.toString().padLeft(2, '0') + '/' +
      value.month.toString().padLeft(2, '0') + '/' + value.year.toString();

  static pw.Widget _field(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            label.toUpperCase(),
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
