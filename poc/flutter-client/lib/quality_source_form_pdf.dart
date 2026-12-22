import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds source-form printouts from saved Quality API records.
/// Values are rendered as recorded; this class does not infer pass/fail status
/// or derive acceptance criteria.
class QualitySourceFormPdf {
  QualitySourceFormPdf._();

  static Future<Uint8List> buildPdi(
    Map<String, dynamic> report,
    PdfPageFormat pageFormat,
  ) async {
    final boxChecks = _asMap(report['boxChecks']);
    final vehicleChecks = _asMap(report['vehicleChecks']);
    final defectCounts = _asMap(report['defectCounts']);
    final defects = <List<String>>[];
    for (final severity in defectCounts.entries) {
      final value = severity.value;
      if (value is Map) {
        for (final defect in _asMap(value).entries) {
          defects.add(<String>[
            _label(severity.key),
            _label(defect.key),
            _value(defect.value),
          ]);
        }
      } else {
        defects.add(<String>[_label(severity.key), 'Total', _value(value)]);
      }
    }

    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: pageFormat,
      margin: const pw.EdgeInsets.all(28),
      build: (context) => <pw.Widget>[
        _title('PRE-DISPATCH INSPECTION REPORT (PDI)'),
        _fieldTable(<List<String>>[
          <String>['Customer name', _value(report['customerName']), 'Product name', _value(report['productName'])],
          <String>['Production date', _value(report['productionDate']), 'Dispatch date', _value(report['dispatchDate'])],
          <String>['Invoice number', _value(report['invoiceNumber']), 'Truck number', _value(report['truckNumber'])],
          <String>['Checked by', _value(report['checkerUsername']), '', ''],
        ]),
        _section('BOX QUALITY CHECKS'),
        _keyValueTable(boxChecks),
        _section('TRUCK / VEHICLE CHECKS'),
        _keyValueTable(vehicleChecks),
        _section('PRODUCTION DEFECT COUNTS'),
        if (defects.isEmpty)
          pw.Text('No defect counts recorded.')
        else
          pw.TableHelper.fromTextArray(
            headers: <String>['Severity', 'Defect', 'Count'],
            data: defects,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
          ),
        pw.SizedBox(height: 12),
        _footer(),
      ],
    ));
    return document.save();
  }

  static Future<Uint8List> buildIncomingKraftPaper(
    Map<String, dynamic> report,
    PdfPageFormat pageFormat,
  ) async {
    final reels = report['reels'] is List ? report['reels'] as List : const <dynamic>[];
    final reelRows = reels.map((raw) {
      final reel = _asMap(raw);
      return <String>[
        _value(reel['rowNumber']),
        _value(reel['reelNumber']),
        _value(reel['sizeInch']),
        _value(reel['weightKg']),
        _value(reel['actualGsm']),
        _value(reel['actualBf']),
      ];
    }).toList();

    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(26),
      build: (context) => <pw.Widget>[
        _title('QUALITY REPORT OF INCOMING KRAFT PAPER'),
        _fieldTable(<List<String>>[
          <String>['Mill name', _value(report['millName']), 'Invoice / Packing Slip', _value(report['invoicePackingSlip'])],
          <String>['Received date', _value(report['receivedDate']), 'Inspected by', _value(report['inspectorUsername'])],
          <String>['Mentioned GSM', _value(report['mentionedGsm']), 'Mentioned BF', _value(report['mentionedBf'])],
        ]),
        _section('REEL OBSERVATIONS'),
        if (reelRows.isEmpty)
          pw.Text('No reel rows recorded.')
        else
          pw.TableHelper.fromTextArray(
            headers: <String>['Row', 'Reel No.', 'Size (Inch)', 'Weight (K.G.)', 'Actual GSM', 'Actual B.F.'],
            data: reelRows,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
          ),
        _section('QUALITY SUMMARY'),
        _fieldTable(<List<String>>[
          <String>['Average GSM', _value(report['averageGsm']), 'Cobb', _value(report['cobbValue'])],
          <String>['R.C.T.', _value(report['rctValue']), 'Ash Percentage', _value(report['ashPercentage'])],
        ]),
        pw.SizedBox(height: 12),
        _footer(),
      ],
    ));
    return document.save();
  }

  static pw.Widget _title(String value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: <pw.Widget>[
      pw.Text(value, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 8),
      pw.Divider(color: PdfColors.grey700),
      pw.SizedBox(height: 8),
    ],
  );

  static pw.Widget _section(String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
    child: pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
  );

  static pw.Widget _fieldTable(List<List<String>> rows) =>
      pw.TableHelper.fromTextArray(
        data: rows,
        border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
        cellStyle: const pw.TextStyle(fontSize: 9),
        cellPadding: const pw.EdgeInsets.all(6),
        cellAlignment: pw.Alignment.centerLeft,
      );

  static pw.Widget _keyValueTable(Map<String, dynamic> values) {
    if (values.isEmpty) return pw.Text('No checks recorded.');
    return pw.TableHelper.fromTextArray(
      headers: <String>['Check', 'Recorded result'],
      data: values.entries.map((entry) => <String>[_label(entry.key), _value(entry.value)]).toList(),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
      cellStyle: const pw.TextStyle(fontSize: 9),
      border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
    );
  }

  static pw.Widget _footer() => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: <pw.Widget>[
      pw.Divider(color: PdfColors.grey500),
      const pw.Text(
        'ERP copy generated from the saved inspection record. Values are reproduced as recorded.',
        style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
      ),
    ],
  );

  static Map<String, dynamic> _asMap(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static String _value(dynamic value) =>
      value == null || value.toString().trim().isEmpty ? '—' : value.toString();

  static String _label(String value) => value
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}
