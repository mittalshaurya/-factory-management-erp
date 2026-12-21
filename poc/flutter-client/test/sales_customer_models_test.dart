import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses the Sales customer directory contract', () {
    final customer = SalesCustomer.fromJson(<String, dynamic>{
      'id': 'customer-1',
      'name': 'Firozabad Traders',
      'category': 'PARAS',
      'active': true,
      'createdAt': '2026-12-21T09:00:00Z',
      'updatedAt': '2026-12-21T09:30:00Z',
      'version': 2,
    });

    expect(customer.id, 'customer-1');
    expect(customer.name, 'Firozabad Traders');
    expect(customer.category, 'PARAS');
    expect(customer.active, isTrue);
    expect(customer.version, 2);
    expect(customer.createdAt, DateTime.utc(2026, 12, 21, 9));
  });

  test('rejects a malformed Sales customer response', () {
    expect(
      () => SalesCustomer.fromJson(<String, dynamic>{'name': 'Missing ID'}),
      throwsFormatException,
    );
  });
}
