class WarehouseInwardView {
  const WarehouseInwardView({
    required this.id, required this.goodsReceiptId, required this.goodsReceiptLineId,
    required this.itemId, required this.itemCode, required this.itemName,
    required this.sourceQuantity, required this.sourceUnitCode,
    required this.checkedQuantity, required this.checkedUnitCode,
    required this.locationId, required this.locationCode, required this.status,
    this.discrepancyNote, this.recordedAt,
  });
  final String id, goodsReceiptId, goodsReceiptLineId, itemId, itemCode, itemName;
  final String sourceQuantity, sourceUnitCode, checkedQuantity, checkedUnitCode;
  final String locationId, locationCode, status;
  final String? discrepancyNote;
  final DateTime? recordedAt;

  factory WarehouseInwardView.fromJson(Map<String, dynamic> json) => WarehouseInwardView(
    id: _warehouseString(json, 'id'),
    goodsReceiptId: _warehouseString(json, 'goodsReceiptId'),
    goodsReceiptLineId: _warehouseString(json, 'goodsReceiptLineId'),
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    itemName: _warehouseString(json, 'itemName'),
    sourceQuantity: _warehouseDecimal(json['sourceQuantity']),
    sourceUnitCode: _warehouseString(json, 'sourceUnitCode'),
    checkedQuantity: _warehouseDecimal(json['checkedQuantity']),
    checkedUnitCode: _warehouseString(json, 'checkedUnitCode'),
    locationId: _warehouseString(json, 'locationId'),
    locationCode: _warehouseString(json, 'locationCode'),
    status: _warehouseString(json, 'status'),
    discrepancyNote: json['discrepancyNote'] as String?,
    recordedAt: json['recordedAt'] == null ? null : DateTime.parse(json['recordedAt'].toString()),
  );
}

class WarehouseIssueableJobCardView {
  const WarehouseIssueableJobCardView({required this.id, required this.jobCardNumber, required this.status});
  final String id, jobCardNumber, status;

  factory WarehouseIssueableJobCardView.fromJson(Map<String, dynamic> json) => WarehouseIssueableJobCardView(
    id: _warehouseString(json, 'id'),
    jobCardNumber: _warehouseString(json, 'jobCardNumber'),
    status: _warehouseString(json, 'status'),
  );
}

class WarehouseReelInput {
  const WarehouseReelInput({required this.reelLabel, required this.quantity});
  final String reelLabel, quantity;
  Map<String, Object?> toJson() => <String, Object?>{
    'reelLabel': reelLabel.trim(), 'quantity': num.parse(quantity),
  };
}

class WarehouseReelView {
  const WarehouseReelView({required this.id, required this.inwardId, required this.itemId,
    required this.itemCode, required this.reelLabel, required this.initialQuantity, required this.baseUnitCode});
  final String id, inwardId, itemId, itemCode, reelLabel, initialQuantity, baseUnitCode;

  factory WarehouseReelView.fromJson(Map<String, dynamic> json) => WarehouseReelView(
    id: _warehouseString(json, 'id'),
    inwardId: _warehouseString(json, 'inwardId'),
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    reelLabel: _warehouseString(json, 'reelLabel'),
    initialQuantity: _warehouseDecimal(json['initialQuantity']),
    baseUnitCode: _warehouseString(json, 'baseUnitCode'),
  );
}

class WarehouseReelBalanceView {
  const WarehouseReelBalanceView({required this.reelId, required this.reelLabel, required this.itemId,
    required this.itemCode, required this.baseUnitCode, required this.locationId, required this.locationCode,
    required this.onHand, required this.reserved, required this.available});
  final String reelId, reelLabel, itemId, itemCode, baseUnitCode, locationId, locationCode;
  final String onHand, reserved, available;

  factory WarehouseReelBalanceView.fromJson(Map<String, dynamic> json) => WarehouseReelBalanceView(
    reelId: _warehouseString(json, 'reelId'),
    reelLabel: json['reelLabel'] as String? ?? '',
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    baseUnitCode: _warehouseString(json, 'baseUnitCode'),
    locationId: _warehouseString(json, 'locationId'),
    locationCode: _warehouseString(json, 'locationCode'),
    onHand: _warehouseDecimal(json['onHand']),
    reserved: _warehouseDecimal(json['reserved']),
    available: _warehouseDecimal(json['available']),
  );
}

class WarehouseStockBalance {
  const WarehouseStockBalance({
    required this.itemId, required this.itemCode, required this.itemName,
    required this.baseUnitCode, required this.locationId, required this.locationCode,
    required this.onHand, required this.reserved, required this.available,
  });
  final String itemId, itemCode, itemName, baseUnitCode, locationId, locationCode;
  final String onHand, reserved, available;

  factory WarehouseStockBalance.fromJson(Map<String, dynamic> json) => WarehouseStockBalance(
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    itemName: _warehouseString(json, 'itemName'),
    baseUnitCode: _warehouseString(json, 'baseUnitCode'),
    locationId: _warehouseString(json, 'locationId'),
    locationCode: _warehouseString(json, 'locationCode'),
    onHand: _warehouseDecimal(json['onHand']),
    reserved: _warehouseDecimal(json['reserved']),
    available: _warehouseDecimal(json['available']),
  );
}

class WarehouseMovementView {
  const WarehouseMovementView({
    required this.id, required this.itemId, required this.itemCode,
    required this.movementType, required this.quantity, this.sourceSystem,
    this.reelId, this.sourceLocationId, this.destinationLocationId,
    this.sourceRecordId, this.reason, this.occurredAt,
  });
  final String id, itemId, itemCode, movementType, quantity;
  final String? sourceSystem;
  final String? reelId, sourceLocationId, destinationLocationId, sourceRecordId, reason;
  final DateTime? occurredAt;

  factory WarehouseMovementView.fromJson(Map<String, dynamic> json) => WarehouseMovementView(
    id: _warehouseString(json, 'id'),
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    movementType: _warehouseString(json, 'movementType'),
    quantity: _warehouseDecimal(json['quantity']),
    reelId: json['reelId'] as String?,
    sourceLocationId: json['sourceLocationId'] as String?,
    destinationLocationId: json['destinationLocationId'] as String?,
    sourceSystem: json['sourceSystem'] as String?,
    sourceRecordId: json['sourceRecordId'] as String?,
    reason: json['reason'] as String?,
    occurredAt: json['occurredAt'] == null ? null : DateTime.parse(json['occurredAt'].toString()),
  );
}

class WarehouseStocktakeLineView {
  const WarehouseStocktakeLineView({
    required this.id, required this.itemId, required this.itemCode, required this.baseUnitCode,
    required this.locationId, required this.locationCode, required this.bookQuantity,
    required this.physicalQuantity, required this.variance, this.reelId,
  });
  final String id, itemId, itemCode, baseUnitCode, locationId, locationCode;
  final String bookQuantity, physicalQuantity, variance;
  final String? reelId;

  factory WarehouseStocktakeLineView.fromJson(Map<String, dynamic> json) => WarehouseStocktakeLineView(
    id: _warehouseString(json, 'id'),
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    baseUnitCode: _warehouseString(json, 'baseUnitCode'),
    locationId: _warehouseString(json, 'locationId'),
    locationCode: _warehouseString(json, 'locationCode'),
    reelId: json['reelId'] as String?,
    bookQuantity: _warehouseDecimal(json['bookQuantity']),
    physicalQuantity: _warehouseDecimal(json['physicalQuantity']),
    variance: _warehouseDecimal(json['variance']),
  );
}

class WarehouseStocktakeView {
  const WarehouseStocktakeView({
    required this.id, required this.reference, required this.status, required this.lines,
    this.countedAt, this.submittedAt, this.reviewedAt, this.reviewNote,
  });
  final String id, reference, status;
  final List<WarehouseStocktakeLineView> lines;
  final DateTime? countedAt, submittedAt, reviewedAt;
  final String? reviewNote;

  factory WarehouseStocktakeView.fromJson(Map<String, dynamic> json) => WarehouseStocktakeView(
    id: _warehouseString(json, 'id'),
    reference: _warehouseString(json, 'reference'),
    status: _warehouseString(json, 'status'),
    lines: (json['lines'] as List<dynamic>? ?? const <dynamic>[])
        .map((value) => WarehouseStocktakeLineView.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false),
    countedAt: json['countedAt'] == null ? null : DateTime.parse(json['countedAt'].toString()),
    submittedAt: json['submittedAt'] == null ? null : DateTime.parse(json['submittedAt'].toString()),
    reviewedAt: json['reviewedAt'] == null ? null : DateTime.parse(json['reviewedAt'].toString()),
    reviewNote: json['reviewNote'] as String?,
  );
}

class WarehouseTransferView {
  const WarehouseTransferView({
    required this.transferGroupId, required this.outgoingMovementId, required this.incomingMovementId,
    required this.itemId, required this.baseUnitCode, required this.quantity,
    required this.sourceLocationId, required this.destinationLocationId,
  });
  final String transferGroupId, outgoingMovementId, incomingMovementId;
  final String itemId, baseUnitCode, quantity, sourceLocationId, destinationLocationId;

  factory WarehouseTransferView.fromJson(Map<String, dynamic> json) => WarehouseTransferView(
    transferGroupId: _warehouseString(json, 'transferGroupId'),
    outgoingMovementId: _warehouseString(json, 'outgoingMovementId'),
    incomingMovementId: _warehouseString(json, 'incomingMovementId'),
    itemId: _warehouseString(json, 'itemId'),
    baseUnitCode: _warehouseString(json, 'baseUnitCode'),
    quantity: _warehouseDecimal(json['quantity']),
    sourceLocationId: _warehouseString(json, 'sourceLocationId'),
    destinationLocationId: _warehouseString(json, 'destinationLocationId'),
  );
}

String _warehouseString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('The Warehouse API response is missing "$key".');
}

String _warehouseDecimal(Object? value) {
  if (value is num || value is String) return value.toString();
  throw const FormatException('The Warehouse API returned an invalid quantity.');
}


class WarehouseFinishedBoxView {
  const WarehouseFinishedBoxView({
    required this.id, required this.boxCode, required this.status,
    this.qualityDecisionReference, this.stockMovementId,
  });
  final String id, boxCode, status;
  final String? qualityDecisionReference, stockMovementId;

  factory WarehouseFinishedBoxView.fromJson(Map<String, dynamic> json) => WarehouseFinishedBoxView(
    id: _warehouseString(json, 'id'),
    boxCode: _warehouseString(json, 'boxCode'),
    status: _warehouseString(json, 'status'),
    qualityDecisionReference: json['qualityDecisionReference'] as String?,
    stockMovementId: json['stockMovementId'] as String?,
  );
}

class WarehouseFinishedBoxBatchView {
  const WarehouseFinishedBoxBatchView({
    required this.id, required this.batchReference, required this.productionJobCardReference,
    required this.itemId, required this.itemCode, required this.itemName, required this.baseUnitCode,
    required this.locationId, required this.locationCode, required this.boxCount,
    required this.availableCount, required this.rejectedCount, required this.pendingQualityCount,
    required this.heldCount, required this.status, required this.boxes,
  });
  final String id, batchReference, productionJobCardReference, itemId, itemCode, itemName, baseUnitCode;
  final String locationId, locationCode, status;
  final int boxCount, availableCount, rejectedCount, pendingQualityCount, heldCount;
  final List<WarehouseFinishedBoxView> boxes;

  factory WarehouseFinishedBoxBatchView.fromJson(Map<String, dynamic> json) => WarehouseFinishedBoxBatchView(
    id: _warehouseString(json, 'id'),
    batchReference: _warehouseString(json, 'batchReference'),
    productionJobCardReference: _warehouseString(json, 'productionJobCardReference'),
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    itemName: _warehouseString(json, 'itemName'),
    baseUnitCode: _warehouseString(json, 'baseUnitCode'),
    locationId: _warehouseString(json, 'locationId'),
    locationCode: _warehouseString(json, 'locationCode'),
    boxCount: (json['boxCount'] as num).toInt(),
    availableCount: (json['availableCount'] as num).toInt(),
    rejectedCount: (json['rejectedCount'] as num).toInt(),
    pendingQualityCount: (json['pendingQualityCount'] as num).toInt(),
    heldCount: (json['heldCount'] as num).toInt(),
    status: _warehouseString(json, 'status'),
    boxes: (json['boxes'] as List<dynamic>? ?? const <dynamic>[])
      .map((value) => WarehouseFinishedBoxView.fromJson(Map<String, dynamic>.from(value as Map)))
      .toList(growable: false),
  );
}


class WarehousePendingQualityBoxView {
  const WarehousePendingQualityBoxView({
    required this.boxId, required this.boxCode, required this.status,
    required this.batchId, required this.batchReference, required this.productionJobCardReference,
    required this.itemId, required this.itemCode, required this.itemName, required this.baseUnitCode,
    required this.locationId, required this.locationCode,
  });
  final String boxId, boxCode, status, batchId, batchReference, productionJobCardReference;
  final String itemId, itemCode, itemName, baseUnitCode, locationId, locationCode;

  factory WarehousePendingQualityBoxView.fromJson(Map<String, dynamic> json) => WarehousePendingQualityBoxView(
    boxId: _warehouseString(json, 'boxId'),
    boxCode: _warehouseString(json, 'boxCode'),
    status: _warehouseString(json, 'status'),
    batchId: _warehouseString(json, 'batchId'),
    batchReference: _warehouseString(json, 'batchReference'),
    productionJobCardReference: _warehouseString(json, 'productionJobCardReference'),
    itemId: _warehouseString(json, 'itemId'),
    itemCode: _warehouseString(json, 'itemCode'),
    itemName: _warehouseString(json, 'itemName'),
    baseUnitCode: _warehouseString(json, 'baseUnitCode'),
    locationId: _warehouseString(json, 'locationId'),
    locationCode: _warehouseString(json, 'locationCode'),
  );
}


class WarehouseEligibleDispatchShipmentView {
  const WarehouseEligibleDispatchShipmentView({
    required this.id, required this.dispatchReference, required this.salesOrderReference,
    required this.customerReference, required this.productReference,
    required this.plannedShipmentQuantity, required this.status,
  });
  final String id, dispatchReference, salesOrderReference, customerReference, productReference, plannedShipmentQuantity, status;

  factory WarehouseEligibleDispatchShipmentView.fromJson(Map<String, dynamic> json) =>
      WarehouseEligibleDispatchShipmentView(
        id: _warehouseString(json, 'id'),
        dispatchReference: _warehouseString(json, 'dispatchReference'),
        salesOrderReference: _warehouseString(json, 'salesOrderReference'),
        customerReference: json['customerReference'] as String? ?? '',
        productReference: json['productReference'] as String? ?? '',
        plannedShipmentQuantity: _warehouseDecimal(json['plannedShipmentQuantity']),
        status: _warehouseString(json, 'status'),
      );
}

class WarehouseDispatchAllocationView {
  const WarehouseDispatchAllocationView({
    required this.allocationReference, required this.dispatchId, required this.batchId, required this.itemId,
    required this.locationId, required this.allocatedQuantity, required this.status,
  });
  final String allocationReference, dispatchId, batchId, itemId, locationId, allocatedQuantity, status;

  factory WarehouseDispatchAllocationView.fromJson(Map<String, dynamic> json) =>
      WarehouseDispatchAllocationView(
        allocationReference: _warehouseString(json, 'allocationReference'),
        dispatchId: _warehouseString(json, 'dispatchId'),
        batchId: _warehouseString(json, 'batchId'),
        itemId: _warehouseString(json, 'itemId'),
        locationId: _warehouseString(json, 'locationId'),
        allocatedQuantity: _warehouseDecimal(json['allocatedQuantity']),
        status: _warehouseString(json, 'status'),
      );
}

class WarehouseAllocatedBoxView {
  const WarehouseAllocatedBoxView({
    required this.boxId, required this.boxCode, required this.itemId,
    required this.locationId, required this.status,
  });
  final String boxId, boxCode, itemId, locationId, status;

  factory WarehouseAllocatedBoxView.fromJson(Map<String, dynamic> json) =>
      WarehouseAllocatedBoxView(
        boxId: _warehouseString(json, 'boxId'),
        boxCode: _warehouseString(json, 'boxCode'),
        itemId: _warehouseString(json, 'itemId'),
        locationId: _warehouseString(json, 'locationId'),
        status: _warehouseString(json, 'status'),
      );
}


class WarehouseCustomerReturnReceipt {
  const WarehouseCustomerReturnReceipt({
    required this.id,
    required this.salesCustomerReturnId,
    required this.dispatchShipmentId,
    required this.originalFinishedBoxId,
    required this.originalBoxCode,
    required this.itemId,
    required this.locationId,
    required this.receiptStatus,
    this.stockMovementId,
    this.returnedFinishedBoxId,
    this.returnedBoxCode,
  });

  final String id;
  final String salesCustomerReturnId;
  final String dispatchShipmentId;
  final String originalFinishedBoxId;
  final String originalBoxCode;
  final String itemId;
  final String locationId;
  final String receiptStatus;
  final String? stockMovementId;
  final String? returnedFinishedBoxId;
  final String? returnedBoxCode;

  factory WarehouseCustomerReturnReceipt.fromJson(Map<String, dynamic> json) =>
      WarehouseCustomerReturnReceipt(
        id: _warehouseString(json, 'id'),
        salesCustomerReturnId: _warehouseString(json, 'salesCustomerReturnId'),
        dispatchShipmentId: _warehouseString(json, 'dispatchShipmentId'),
        originalFinishedBoxId: _warehouseString(json, 'originalFinishedBoxId'),
        originalBoxCode: _warehouseString(json, 'originalBoxCode'),
        itemId: _warehouseString(json, 'itemId'),
        locationId: _warehouseString(json, 'locationId'),
        receiptStatus: _warehouseString(json, 'receiptStatus'),
        stockMovementId: json['stockMovementId'] as String?,
        returnedFinishedBoxId: json['returnedFinishedBoxId'] as String?,
        returnedBoxCode: json['returnedBoxCode'] as String?,
      );
}

class WarehouseCustomerReturnQualityItem {
  const WarehouseCustomerReturnQualityItem({
    required this.id,
    required this.salesCustomerReturnId,
    required this.dispatchShipmentId,
    required this.originalFinishedBoxId,
    required this.originalBoxCode,
    required this.itemId,
    required this.itemCode,
    required this.itemName,
    required this.locationId,
    required this.locationCode,
    required this.receiptStatus,
  });

  final String id;
  final String salesCustomerReturnId;
  final String dispatchShipmentId;
  final String originalFinishedBoxId;
  final String originalBoxCode;
  final String itemId;
  final String itemCode;
  final String itemName;
  final String locationId;
  final String locationCode;
  final String receiptStatus;

  factory WarehouseCustomerReturnQualityItem.fromJson(Map<String, dynamic> json) =>
      WarehouseCustomerReturnQualityItem(
        id: _warehouseString(json, 'id'),
        salesCustomerReturnId: _warehouseString(json, 'salesCustomerReturnId'),
        dispatchShipmentId: _warehouseString(json, 'dispatchShipmentId'),
        originalFinishedBoxId: _warehouseString(json, 'originalFinishedBoxId'),
        originalBoxCode: _warehouseString(json, 'originalBoxCode'),
        itemId: _warehouseString(json, 'itemId'),
        itemCode: _warehouseString(json, 'itemCode'),
        itemName: _warehouseString(json, 'itemName'),
        locationId: _warehouseString(json, 'locationId'),
        locationCode: _warehouseString(json, 'locationCode'),
        receiptStatus: _warehouseString(json, 'receiptStatus'),
      );
}

class WarehouseCustomerReturnQueueItem {
  const WarehouseCustomerReturnQueueItem({
    required this.id,
    required this.returnReference,
    required this.dispatchShipmentId,
    required this.requestedQuantity,
    required this.receivedBoxCount,
    required this.pendingQualityCount,
    required this.qualityApprovedCount,
    required this.qualityRejectedCount,
  });

  final String id;
  final String returnReference;
  final String dispatchShipmentId;
  final String requestedQuantity;
  final int receivedBoxCount;
  final int pendingQualityCount;
  final int qualityApprovedCount;
  final int qualityRejectedCount;

  factory WarehouseCustomerReturnQueueItem.fromJson(Map<String, dynamic> json) =>
      WarehouseCustomerReturnQueueItem(
        id: _warehouseString(json, 'id'),
        returnReference: _warehouseString(json, 'returnReference'),
        dispatchShipmentId: _warehouseString(json, 'dispatchShipmentId'),
        requestedQuantity: _warehouseDecimal(json['requestedQuantity']),
        receivedBoxCount: (json['receivedBoxCount'] as num?)?.toInt() ?? 0,
        pendingQualityCount: (json['pendingQualityCount'] as num?)?.toInt() ?? 0,
        qualityApprovedCount: (json['qualityApprovedCount'] as num?)?.toInt() ?? 0,
        qualityRejectedCount: (json['qualityRejectedCount'] as num?)?.toInt() ?? 0,
      );
}
