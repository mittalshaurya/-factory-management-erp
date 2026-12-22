import 'package:flutter_test/flutter_test.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';

void main() {
  group('Warehouse API models', () {
    test('parses derived stock balances without losing decimal precision', () {
      final value = WarehouseStockBalance.fromJson(<String, dynamic>{
        'itemId': 'item-1',
        'locationId': 'location-1',
        'onHandBase': 125.75,
        'reservedBase': 20.25,
        'availableBase': 105.5,
      });
      expect(value.onHandBase, 125.75);
      expect(value.reservedBase, 20.25);
      expect(value.availableBase, 105.5);
    });

    test('parses an immutable stock movement and nullable locations', () {
      final value = WarehouseStockMovement.fromJson(<String, dynamic>{
        'id': 'movement-1',
        'itemId': 'item-1',
        'movementType': 'INWARD',
        'quantityBase': '100.125',
        'sourceLocationId': null,
        'destinationLocationId': 'location-1',
        'sourceType': 'PURCHASES_GOODS_RECEIPT',
        'sourceId': 'receipt-line-1',
        'idempotencyKey': 'inward-1',
        'reason': 'Accepted inward',
        'occurredAt': '2026-12-22T10:00:00Z',
      });
      expect(value.movementType, 'INWARD');
      expect(value.quantityBase, 100.125);
      expect(value.sourceLocationId, isNull);
      expect(value.destinationLocationId, 'location-1');
    });

    test('parses a stocktake and its book-to-physical variance', () {
      final value = WarehouseStocktake.fromJson(<String, dynamic>{
        'id': 'stocktake-1',
        'stocktakeDate': '2026-12-22',
        'status': 'SUBMITTED',
        'lines': <Object?>[
          <String, dynamic>{
            'id': 'line-1',
            'itemId': 'item-1',
            'locationId': 'location-1',
            'bookQuantityBase': 40,
            'physicalQuantityBase': 38.5,
            'varianceBase': -1.5,
          },
        ],
      });
      expect(value.status, 'SUBMITTED');
      expect(value.lines.single.bookQuantityBase, 40);
      expect(value.lines.single.varianceBase, -1.5);
    });
  });
}
