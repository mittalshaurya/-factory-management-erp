
import 'package:flutter_test/flutter_test.dart';
import 'package:factory_employee_client_poc/api/erp_models.dart';

void main() {
  group('Purchases response models', () {
    test('parses supplier contact and active state', () {
      final supplier = PurchaseSupplier.fromJson(<String, dynamic>{
        'id': 'supplier-1', 'code': 'SUP-1', 'name': 'Paper Supplier',
        'contactPerson': 'Accounts', 'phone': '9876543210',
        'email': 'accounts@example.test', 'active': true,
      });
      expect(supplier.code, 'SUP-1');
      expect(supplier.active, isTrue);
      expect(supplier.contactPerson, 'Accounts');
    });

    test('parses purchase-order lines and received quantities', () {
      final order = PurchaseOrder.fromJson(<String, dynamic>{
        'id': 'po-1', 'orderNumber': 'PO-2026-000001',
        'supplierId': 'supplier-1', 'supplierCode': 'SUP-1',
        'supplierName': 'Paper Supplier', 'orderDate': '2026-12-22',
        'lines': <Object?>[
          <String, Object?>{
            'id': 'line-1', 'lineNumber': 1, 'category': 'STANDARD_GOODS',
            'description': 'Corrugation adhesive', 'unitId': 'u-1',
            'unitCode': 'KG', 'unitName': 'Kilogram',
            'orderedQuantity': 125.5, 'receivedQuantity': 25.5,
            'outstandingQuantity': 100.0, 'overReceived': false,
          },
        ],
      });
      expect(order.orderNumber, 'PO-2026-000001');
      expect(order.lines.single.orderedQuantity, '125.5');
      expect(order.lines.single.outstandingQuantity, '100.0');
    });

    test('parses goods receipt and over-receipt flag', () {
      final receipt = GoodsReceipt.fromJson(<String, dynamic>{
        'id': 'gr-1', 'receiptNumber': 'GR-2026-000001',
        'purchaseOrderId': 'po-1', 'purchaseOrderNumber': 'PO-2026-000001',
        'receiptDate': '2026-12-22', 'stage': 'RECEIVED',
        'lines': <Object?>[
          <String, Object?>{
            'id': 'grl-1', 'purchaseOrderLineId': 'line-1',
            'lineNumber': 1, 'description': 'Corrugation adhesive',
            'unitCode': 'KG', 'receivedQuantity': 110.0,
            'cumulativeReceivedQuantity': 110.0,
            'outstandingQuantity': -10.0, 'overReceived': true,
          },
        ],
      });
      expect(receipt.lines.single.receivedQuantity, '110.0');
      expect(receipt.lines.single.overReceived, isTrue);
    });
  });
}
