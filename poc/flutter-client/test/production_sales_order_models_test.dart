import 'package:factory_employee_client_poc/api/erp_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Production Sales Order option preserves the selected specification and unit', () {
    final order = ProductionSalesOrderOption.fromJson(<String, dynamic>{
      'id': 'order-1',
      'salesOrderNumber': 'SO-100',
      'customerName': 'Example customer',
      'boxSpecificationVersionId': 'spec-version-4',
      'specificationCode': 'BX-01',
      'specificationName': 'Standard box',
      'specificationVersionNumber': 4,
      'orderQuantity': 1200,
      'quantityUnitCode': 'BOX',
      'dueDate': '2027-01-10',
      'status': 'DRAFT',
    });

    expect(order.id, 'order-1');
    expect(order.boxSpecificationVersionId, 'spec-version-4');
    expect(order.specificationVersionNumber, 4);
    expect(order.quantityUnitCode, 'BOX');
  });

  test('Production Job Card model keeps authoritative Sales references nullable for legacy rows', () {
    final job = ProductionJobCardView.fromJson(<String, dynamic>{
      'id': 'job-1',
      'jobCardNumber': 'JC-100',
      'salesOrderId': 'order-1',
      'salesOrderReference': 'SO-100',
      'salesBoxSpecificationVersionId': 'spec-version-4',
      'salesOrderRevisionAtCreation': 1,
      'salesOrderReviewedRevision': 1,
      'salesOrderRevisionPending': 2,
      'salesOrderReviewRequired': true,
      'specificationVersion': 'BX-01-v4',
      'plannedQuantity': 600,
      'plannedQuantityUnit': 'BOX',
      'quantityUnit': 'SHEETS',
      'materialReady': false,
      'status': 'PLANNED',
    });

    expect(job.salesOrderId, 'order-1');
    expect(job.salesBoxSpecificationVersionId, 'spec-version-4');
    expect(job.salesOrderRevisionAtCreation, 1);
    expect(job.salesOrderRevisionPending, 2);
    expect(job.salesOrderReviewRequired, isTrue);
    expect(job.salesOrderReference, 'SO-100');

    final legacy = ProductionJobCardView.fromJson(<String, dynamic>{
      'id': 'job-legacy',
      'jobCardNumber': 'JC-OLD',
      'salesOrderReference': 'SO-OLD',
      'specificationVersion': '1',
      'plannedQuantity': 100,
      'plannedQuantityUnit': 'BOX',
      'quantityUnit': 'SHEETS',
      'materialReady': false,
      'status': 'PLANNED',
    });
    expect(legacy.salesOrderId, isNull);
    expect(legacy.salesBoxSpecificationVersionId, isNull);
  });
}
