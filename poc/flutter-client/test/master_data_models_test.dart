import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses units, item masters, conversions and storage locations', () {
    final unit = UnitOfMeasure.fromJson(<String, dynamic>{
      'id': 'unit-1', 'code': 'KG', 'name': 'Kilogram',
      'decimalPlaces': 3, 'active': true,
      'createdAt': '2026-12-21T08:00:00Z', 'updatedAt': '2026-12-21T08:00:00Z',
    });
    final item = ItemMaster.fromJson(<String, dynamic>{
      'id': 'item-1', 'code': 'RESIN-01', 'name': 'Resin',
      'category': 'Raw material', 'baseUnitId': 'unit-1',
      'baseUnitCode': 'KG', 'baseUnitName': 'Kilogram',
      'createdAt': '2026-12-21T08:00:00Z', 'updatedAt': '2026-12-21T08:00:00Z',
      'specificationNotes': 'Supplier specification on file', 'active': true,
    });
    final conversion = ItemUnitConversion.fromJson(<String, dynamic>{
      'id': 'conversion-1', 'itemId': 'item-1', 'unitId': 'bag-1',
      'unitCode': 'BAG', 'unitName': 'Bag', 'baseUnit': false,
      'factorToBase': 25.5, 'createdAt': '2026-12-21T08:00:00Z',
    });
    final location = StorageLocation.fromJson(<String, dynamic>{
      'id': 'location-1', 'code': 'RM-AREA', 'name': 'Raw material area',
      'locationType': 'AREA', 'parentId': null, 'description': 'Descriptive only',
      'active': true, 'createdAt': '2026-12-21T08:00:00Z', 'updatedAt': '2026-12-21T08:00:00Z',
    });

    expect(unit.code, 'KG');
    expect(unit.decimalPlaces, 3);
    expect(item.baseUnitId, 'unit-1');
    expect(item.specificationNotes, 'Supplier specification on file');
    expect(conversion.factorToBase, 25.5);
    expect(conversion.baseUnit, isFalse);
    expect(location.locationType, 'AREA');
    expect(location.parentId, isNull);
  });

  test('rejects malformed required master-data response fields', () {
    expect(() => UnitOfMeasure.fromJson(<String, dynamic>{'id': 'unit-1'}), throwsFormatException);
    expect(() => ItemMaster.fromJson(<String, dynamic>{'id': 'item-1'}), throwsFormatException);
    expect(() => StorageLocation.fromJson(<String, dynamic>{'id': 'location-1'}), throwsFormatException);
  });
}
