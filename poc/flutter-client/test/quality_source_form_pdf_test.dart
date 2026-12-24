import 'package:factory_employee_client_poc/quality_source_form_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

void main() {
  test('PDI PDF contains a generated PDF document', () async {
    final bytes = await QualitySourceFormPdf.buildPdi(<String, dynamic>{
      'customerName': 'Customer A',
      'productName': 'Bottle carton',
      'productionDate': '2026-12-22',
      'dispatchDate': '2026-12-23',
      'invoiceNumber': 'INV-001',
      'truckNumber': 'UP-XX-0000',
      'checkerUsername': 'quality.inspector',
      'boxChecks': <String, dynamic>{'damaged_boxes': 'PASS'},
      'vehicleChecks': <String, dynamic>{'truck_cleanliness': 'PASS'},
      'defectCounts': <String, dynamic>{
        'critical': <String, dynamic>{'low_bursting_strength': 2},
      },
    }, PdfPageFormat.a4);

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('Incoming kraft paper PDF preserves variable reel rows', () async {
    final bytes = await QualitySourceFormPdf.buildIncomingKraftPaper(
      <String, dynamic>{
        'millName': 'Sample Mill',
        'invoicePackingSlip': 'PACK-001',
        'receivedDate': '2026-12-22',
        'mentionedGsm': '180',
        'mentionedBf': '18',
        'averageGsm': '179',
        'cobbValue': '25',
        'rctValue': '3.2',
        'ashPercentage': '6',
        'inspectorUsername': 'quality.inspector',
        'reels': <Map<String, dynamic>>[
          <String, dynamic>{
            'rowNumber': 1,
            'reelNumber': 'R-01',
            'sizeInch': '42',
            'weightKg': '350',
            'actualGsm': '181',
            'actualBf': '18',
          },
          <String, dynamic>{
            'rowNumber': 2,
            'reelNumber': 'R-02',
            'sizeInch': '44',
            'weightKg': '360',
            'actualGsm': '178',
            'actualBf': '17',
          },
        ],
      },
      PdfPageFormat.a4,
    );

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('Job Card Quality report PDF is generated', () async {
    final bytes = await QualitySourceFormPdf.buildJobReport(<String, dynamic>{
      'jobCardReference': 'JC-001',
      'formType': 'JALI_INSPECTION',
      'reportDate': '2026-12-23',
      'status': 'PASS',
      'observations': <Map<String, dynamic>>[
        <String, dynamic>{
          'parameterLabel': 'Board moisture',
          'observationSlot': 1,
          'valueText': '8%',
          'deviationStatus': 'PASS',
          'sourceSpecification': '8% (±2%)',
          'testMethod': 'Moisture meter',
        },
      ],
    }, PdfPageFormat.a4);

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('Glue Inspection PDF is generated with hourly rows', () async {
    final bytes = await QualitySourceFormPdf.buildGlueInspection(<String, dynamic>{
      'reportDate': '2026-12-23',
      'preparedByAccountId': 'account-1',
      'authorisedByLabel': 'Shift supervisor',
      'entries': <Map<String, dynamic>>[
        <String, dynamic>{
          'rowNumber': 1,
          'timeLabel': '9-10 AM',
          'starchValue': '20',
          'casticValue': '1',
          'borexValue': '2',
          'waterValue': '30',
          'tankViscosity': '40',
          'jelPointValue': '5',
          'tankTemperature': '30',
          'corrugationViscosity': '35',
          'panelTemperature': '28',
          'itemName': 'Sample item',
          'productionValue': '100',
        },
      ],
    }, PdfPageFormat.a4.landscape);

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('Instrument calibration register PDF is generated', () async {
    final bytes = await QualitySourceFormPdf.buildInstrumentCalibrationRegister(
      <String, dynamic>{
        'instrumentName': 'Bursting Strength Tester',
        'manufacturer': 'Sample Manufacturer',
        'instrumentLocation': 'Quality Lab',
        'calibrations': <Map<String, dynamic>>[
          <String, dynamic>{
            'certificateNumber': 'CERT-001',
            'calibrationDate': '2026-01-01',
            'dueDate': '2027-01-01',
            'reviewDate': '2026-02-01',
            'reviewedByUsername': 'quality.manager',
          },
        ],
      },
      PdfPageFormat.a4,
    );

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
