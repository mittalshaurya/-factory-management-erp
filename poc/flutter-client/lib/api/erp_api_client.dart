import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'erp_models.dart';
import 'warehouse_models.dart';
abstract interface class SecureValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureValueStore implements SecureValueStore {
  FlutterSecureValueStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// POC client for the backend's JSESSIONID + CookieCsrfTokenRepository flow.\n/// Session cookies and CSRF state are kept in OS-backed secure storage only.\nclass ErpApiClient {\n  Future<List<MachineView>> listMachines() async {
    final Object? result = await _send('GET', '/api/masters/machines');
    if (result is! List<dynamic>) throw const ApiException(null, 'The machine list response was invalid.');
    return result.map((value) => MachineView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<MachineView> createMachine({
    required String machineCode,
    required String name,
    required String machineType,
    String? manufacturer,
    String? modelNumber,
    String? serialNumber,
    String? specificationNotes,
    DateTime? installationDate,
    String? locationDescription,
  }) async {
    final Object? result = await _send('POST', '/api/masters/machines',
      body: <String, Object?>{
        'machineCode': machineCode.trim(),
        'name': name.trim(),
        'machineType': machineType.trim(),
        'manufacturer': manufacturer?.trim(),
        'modelNumber': modelNumber?.trim(),
        'serialNumber': serialNumber?.trim(),
        'specificationNotes': specificationNotes?.trim(),
        'installationDate': installationDate == null ? null : _dateOnly(installationDate),
        'locationDescription': locationDescription?.trim(),
      }, includeCsrf: true);
    return MachineView.fromJson(_asObject(result));
  }

  Future<MachineView> updateMachine({
    required String id,
    required String name,
    required String machineType,
    required bool active,
    String? manufacturer,
    String? modelNumber,
    String? serialNumber,
    String? specificationNotes,
    DateTime? installationDate,
    String? locationDescription,
  }) async {
    final Object? result = await _send('PUT', '/api/masters/machines/${Uri.encodeComponent(id)}',
      body: <String, Object?>{
        'name': name.trim(),
        'machineType': machineType.trim(),
        'active': active,
        if (manufacturer != null && manufacturer.trim().isNotEmpty) 'manufacturer': manufacturer.trim(),
        if (modelNumber != null && modelNumber.trim().isNotEmpty) 'modelNumber': modelNumber.trim(),
        if (serialNumber != null && serialNumber.trim().isNotEmpty) 'serialNumber': serialNumber.trim(),
        if (specificationNotes != null && specificationNotes.trim().isNotEmpty)
          'specificationNotes': specificationNotes.trim(),
        if (installationDate != null) 'installationDate': _dateOnly(installationDate),
        if (locationDescription != null && locationDescription.trim().isNotEmpty)
          'locationDescription': locationDescription.trim(),
      }, includeCsrf: true);
    return MachineView.fromJson(_asObject(result));
  }

  Future<List<UnitOfMeasure>> listUnits() async {
    final Object? result = await _send('GET', '/api/masters/units');
    if (result is! List<dynamic>) throw const ApiException(null, 'The unit list response was invalid.');
    return result.map((value) => UnitOfMeasure.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<UnitOfMeasure> createUnit({
    required String code,
    required String name,
    required int decimalPlaces,
  }) async {
    final Object? result = await _send('POST', '/api/masters/units',
      body: <String, Object?>{'code': code.trim(), 'name': name.trim(), 'decimalPlaces': decimalPlaces},
      includeCsrf: true);
    return UnitOfMeasure.fromJson(_asObject(result));
  }



  Future<UnitOfMeasure> updateUnit({
    required String id,
    required String code,
    required String name,
    required int decimalPlaces,
    required bool active,
  }) async {
    final Object? result = await _send('PUT', '/api/masters/units/${Uri.encodeComponent(id)}',
      body: <String, Object?>{'code': code.trim(), 'name': name.trim(),
        'decimalPlaces': decimalPlaces, 'active': active}, includeCsrf: true);
    return UnitOfMeasure.fromJson(_asObject(result));
  }



  Future<List<ItemMaster>> listItems() async {
    final Object? result = await _send('GET', '/api/masters/items');
    if (result is! List<dynamic>) throw const ApiException(null, 'The item list response was invalid.');
    return result.map((value) => ItemMaster.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<ItemMaster> createItem({
    required String code,
    required String name,
    required String baseUnitId,
    required String itemType,
    String? category,
    String? specificationNotes,
  }) async {
    final Object? result = await _send('POST', '/api/masters/items',
      body: <String, Object?>{
        'code': code.trim(),
        'name': name.trim(),
        'baseUnitId': baseUnitId,
        'itemType': itemType,
        if (category != null && category.trim().isNotEmpty) 'category': category.trim(),
        if (specificationNotes != null && specificationNotes.trim().isNotEmpty)
          'specificationNotes': specificationNotes.trim(),
      }, includeCsrf: true);
    return ItemMaster.fromJson(_asObject(result));
  }



  Future<ItemMaster> updateItem({
    required String id,
    required String code,
    required String name,
    required String baseUnitId,
    required String itemType,
    required bool active,
    String? category,
    String? specificationNotes,
  }) async {
    final Object? result = await _send('PUT', '/api/masters/items/${Uri.encodeComponent(id)}',
      body: <String, Object?>{
        'code': code.trim(),
        'name': name.trim(),
        'baseUnitId': baseUnitId,
        'itemType': itemType,
        'active': active,
        if (category != null && category.trim().isNotEmpty) 'category': category.trim(),
        if (specificationNotes != null && specificationNotes.trim().isNotEmpty)
          'specificationNotes': specificationNotes.trim(),
      }, includeCsrf: true);
    return ItemMaster.fromJson(_asObject(result));
  }



  Future<List<ItemUnitConversion>> listItemConversions(String itemId) async {
    final Object? result = await _send('GET',
      '/api/masters/items/${Uri.encodeComponent(itemId)}/conversions');
    if (result is! List<dynamic>) throw const ApiException(null, 'The item conversion response was invalid.');
    return result.map((value) => ItemUnitConversion.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<ItemUnitConversion> addItemConversion({
    required String itemId,
    required String unitId,
    required double factorToBase,
  }) async {
    final Object? result = await _send('POST',
      '/api/masters/items/${Uri.encodeComponent(itemId)}/conversions',
      body: <String, Object?>{'unitId': unitId, 'factorToBase': factorToBase},
      includeCsrf: true);
    return ItemUnitConversion.fromJson(_asObject(result));
  }



  Future<List<StorageLocation>> listLocations() async {
    final Object? result = await _send('GET', '/api/masters/locations');
    if (result is! List<dynamic>) throw const ApiException(null, 'The storage-location response was invalid.');
    return result.map((value) => StorageLocation.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<StorageLocation> createLocation({
    required String code,
    required String name,
    required String locationType,
    String? parentId,
    String? description,
  }) async {
    final Object? result = await _send('POST', '/api/masters/locations',
      body: <String, Object?>{
        'code': code.trim(),
        'name': name.trim(),
        'locationType': locationType.trim(),
        if (parentId != null) 'parentId': parentId,
        if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
      }, includeCsrf: true);
    return StorageLocation.fromJson(_asObject(result));
  }



  Future<StorageLocation> updateLocation({
    required String id,
    required String code,
    required String name,
    required String locationType,
    required String? parentId,
    required bool active,
    String? description,
  }) async {
    final Object? result = await _send('PUT', '/api/masters/locations/${Uri.encodeComponent(id)}',
      body: <String, Object?>{
        'code': code.trim(),
        'name': name.trim(),
        'locationType': locationType.trim(),
        'parentId': parentId,
        'active': active,
        if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
      }, includeCsrf: true);
    return StorageLocation.fromJson(_asObject(result));
  }




  Future<List<WarehouseInwardView>> listWarehouseInwards() async {
    final Object? result = await _send('GET', '/api/warehouse/inwards');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse inward response was invalid.');
    return result.map((value) => WarehouseInwardView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }


  Future<List<WarehouseReelView>> registerWarehouseInwardReels({
    required String inwardId, required List<WarehouseReelInput> reels,
  }) async {
    final Object? result = await _send('POST',
      '/api/warehouse/inwards/${Uri.encodeComponent(inwardId)}/reels',
      body: <String, Object?>{'reels': reels.map((value) => value.toJson()).toList()},
      includeCsrf: true);
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse reel registration response was invalid.');
    return result.map((value) => WarehouseReelView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<WarehouseReelView>> listWarehouseInwardReels(String inwardId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/inwards/${Uri.encodeComponent(inwardId)}/reels');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse reel response was invalid.');
    return result.map((value) => WarehouseReelView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseReelBalanceView> getWarehouseReelBalance({
    required String reelId, required String locationId,
  }) async {
    final Object? result = await _send('GET',
      '/api/warehouse/reels/${Uri.encodeComponent(reelId)}/balance?locationId=${Uri.encodeQueryComponent(locationId)}');
    return WarehouseReelBalanceView.fromJson(_asObject(result));
  }


  Future<List<WarehouseIssueableJobCardView>> listWarehouseIssueableJobCards() async {
    final Object? result = await _send('GET', '/api/warehouse/material-issues/job-cards');
    if (result is! List<dynamic>) throw const ApiException(null, 'The issueable Job Card response was invalid.');
    return result.map((value) => WarehouseIssueableJobCardView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<WarehouseReelBalanceView>> listWarehouseAvailableReels(String locationId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/reels/available?locationId=${Uri.encodeQueryComponent(locationId)}');
    if (result is! List<dynamic>) throw const ApiException(null, 'The available reel response was invalid.');
    return result.map((value) => WarehouseReelBalanceView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseMovementView> issueWarehouseMaterialToJobCard({
    required String jobCardId, required String reelId, required String locationId,
    required String quantity, required String idempotencyKey, required String reason,
    String? fifoOverrideReason,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/material-issues',
      body: <String, Object?>{
        'jobCardId': jobCardId, 'reelId': reelId, 'locationId': locationId,
        'quantity': num.parse(quantity), 'idempotencyKey': idempotencyKey,
        'reason': reason.trim(),
        if (fifoOverrideReason != null && fifoOverrideReason.trim().isNotEmpty)
          'fifoOverrideReason': fifoOverrideReason.trim(),
      }, includeCsrf: true);
    return WarehouseMovementView.fromJson(_asObject(result));
  }

  Future<List<WarehouseMovementView>> listWarehouseMaterialIssues(String jobCardId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/material-issues?jobCardId=${Uri.encodeQueryComponent(jobCardId)}');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Job Card material issue response was invalid.');
    return result.map((value) => WarehouseMovementView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseMovementView> reverseWarehouseMaterialIssue({
    required String movementId, required String reason,
  }) async {
    final Object? result = await _send('POST',
      '/api/warehouse/material-issues/${Uri.encodeComponent(movementId)}/reverse',
      body: <String, Object?>{'reason': reason.trim()}, includeCsrf: true);
    return WarehouseMovementView.fromJson(_asObject(result));
  }

  Future<WarehouseFinishedBoxBatchView> receiveWarehouseFinishedBoxBatch({
    required String batchReference,
    required String productionJobCardReference,
    String? itemId,
    required String locationId,
    required int boxCount,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/finished-box-batches',
      body: <String, Object?>{
        'batchReference': batchReference.trim(),
        'productionJobCardReference': productionJobCardReference.trim(),
        if (itemId != null && itemId.isNotEmpty) 'itemId': itemId,
        'locationId': locationId,
        'boxCount': boxCount,
      }, includeCsrf: true);
    return WarehouseFinishedBoxBatchView.fromJson(_asObject(result));
  }

  Future<List<WarehouseFinishedBoxBatchView>> listWarehouseFinishedBoxBatches() async {
    final Object? result = await _send('GET', '/api/warehouse/finished-box-batches');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The finished-box batch response was invalid.');
    }
    return result.map((value) => WarehouseFinishedBoxBatchView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseFinishedBoxBatchView> getWarehouseFinishedBoxBatch(String batchId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/finished-box-batches/' + Uri.encodeComponent(batchId));
    return WarehouseFinishedBoxBatchView.fromJson(_asObject(result));
  }

  Future<List<WarehousePendingQualityBoxView>> listPendingQualityFinishedBoxes() async {
    final Object? result = await _send('GET', '/api/warehouse/finished-boxes/pending-quality');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The pending finished-box Quality queue response was invalid.');
    }
    return result.map((value) => WarehousePendingQualityBoxView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseFinishedBoxView> scanWarehouseFinishedBox(String boxCode) async {
    final Object? result = await _send('GET',
      '/api/warehouse/finished-boxes/' + Uri.encodeComponent(boxCode));
    return WarehouseFinishedBoxView.fromJson(_asObject(result));
  }


  Future<List<WarehouseEligibleDispatchShipmentView>> listWarehouseEligibleDispatchShipments() async {
    final Object? result = await _send('GET', '/api/warehouse/dispatch-allocations/eligible-shipments');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The eligible Dispatch shipment response was invalid.');
    }
    return result.map((value) => WarehouseEligibleDispatchShipmentView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseDispatchAllocationView> allocateWarehouseFinishedBoxesForDispatch({
    required String dispatchShipmentId, required String batchId, required String itemId, required String locationId,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/dispatch-allocations',
      body: <String, Object?>{
        'dispatchShipmentId': dispatchShipmentId, 'batchId': batchId, 'itemId': itemId, 'locationId': locationId,
      }, includeCsrf: true);
    return WarehouseDispatchAllocationView.fromJson(_asObject(result));
  }

  Future<WarehouseDispatchAllocationView> getWarehouseDispatchAllocation(String dispatchShipmentId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/dispatch-allocations/' + Uri.encodeComponent(dispatchShipmentId));
    return WarehouseDispatchAllocationView.fromJson(_asObject(result));
  }

  Future<List<WarehouseAllocatedBoxView>> listWarehouseDispatchAllocationBoxes(String dispatchShipmentId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/dispatch-allocations/' + Uri.encodeComponent(dispatchShipmentId) + '/boxes');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The allocated QR box response was invalid.');
    }
    return result.map((value) => WarehouseAllocatedBoxView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<WarehouseInwardView>> listPendingQualityWarehouseInwards() async {
    final Object? result = await _send('GET', '/api/warehouse/inwards/pending-quality');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The pending Quality inward response was invalid.');
    }
    return result.map((value) => WarehouseInwardView.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
  }



  Future<WarehouseInwardView> recordWarehouseInward({
    required String goodsReceiptId,
    required String goodsReceiptLineId,
    required String itemId,
    required String sourceQuantity,
    required String sourceUnitId,
    required String checkedQuantity,
    required String checkedUnitId,
    required String locationId,
    String? discrepancyNote,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/inwards',
      body: <String, Object?>{
        'goodsReceiptId': goodsReceiptId,
        'goodsReceiptLineId': goodsReceiptLineId,
        'itemId': itemId,
        'sourceQuantity': num.parse(sourceQuantity),
        'sourceUnitId': sourceUnitId,
        'checkedQuantity': num.parse(checkedQuantity),
        'checkedUnitId': checkedUnitId,
        'locationId': locationId,
        if (discrepancyNote != null && discrepancyNote.trim().isNotEmpty)
          'discrepancyNote': discrepancyNote.trim(),
      }, includeCsrf: true);
    return WarehouseInwardView.fromJson(_asObject(result));
  }



  Future<WarehouseStockBalance> getWarehouseStock({required String itemId, required String locationId}) async {
    final Object? result = await _send('GET',
      '/api/warehouse/stock?itemId=${Uri.encodeQueryComponent(itemId)}&locationId=${Uri.encodeQueryComponent(locationId)}');
    return WarehouseStockBalance.fromJson(_asObject(result));
  }



  Future<List<WarehouseMovementView>> listWarehouseMovements(String itemId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/movements?itemId=${Uri.encodeQueryComponent(itemId)}');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse movement response was invalid.');
    return result.map((value) => WarehouseMovementView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<WarehouseTransferView> transferWarehouseStock({
    required String itemId,
    required String sourceLocationId,
    required String destinationLocationId,
    required String quantity,
    required String idempotencyKey,
    required String reason,
    String? reelId,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/transfers',
      body: <String, Object?>{
        'itemId': itemId,
        'sourceLocationId': sourceLocationId,
        'destinationLocationId': destinationLocationId,
        if (reelId != null) 'reelId': reelId,
        'quantity': num.parse(quantity),
        'idempotencyKey': idempotencyKey,
        'reason': reason.trim(),
      }, includeCsrf: true);
    return WarehouseTransferView.fromJson(_asObject(result));
  }



  Future<List<WarehouseStocktakeView>> listWarehouseStocktakes() async {
    final Object? result = await _send('GET', '/api/warehouse/stocktakes');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse stocktake response was invalid.');
    return result.map((value) => WarehouseStocktakeView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<WarehouseStocktakeView> createWarehouseStocktake() async {
    final Object? result = await _send('POST', '/api/warehouse/stocktakes', includeCsrf: true);
    return WarehouseStocktakeView.fromJson(_asObject(result));
  }



  Future<WarehouseStocktakeView> getWarehouseStocktake(String stocktakeId) async {
    final Object? result = await _send('GET', '/api/warehouse/stocktakes/${Uri.encodeComponent(stocktakeId)}');
    return WarehouseStocktakeView.fromJson(_asObject(result));
  }



  Future<WarehouseStocktakeView> addWarehouseStocktakeLine({
    required String stocktakeId,
    required String itemId,
    required String locationId,
    required String physicalQuantity,
    String? reelId,
  }) async {
    final Object? result = await _send('POST',
      '/api/warehouse/stocktakes/${Uri.encodeComponent(stocktakeId)}/lines',
      body: <String, Object?>{
        'itemId': itemId,
        'locationId': locationId,
        if (reelId != null) 'reelId': reelId,
        'physicalQuantity': num.parse(physicalQuantity),
      }, includeCsrf: true);
    return WarehouseStocktakeView.fromJson(_asObject(result));
  }



  Future<WarehouseStocktakeView> submitWarehouseStocktake(String stocktakeId) async {
    final Object? result = await _send('POST',
      '/api/warehouse/stocktakes/${Uri.encodeComponent(stocktakeId)}/submit', includeCsrf: true);
    return WarehouseStocktakeView.fromJson(_asObject(result));
  }



  Future<WarehouseStocktakeView> reviewWarehouseStocktake({
    required String stocktakeId,
    required String reason,
    required bool approve,
  }) async {
    final String action = approve ? 'approve' : 'reject';
    final Object? result = await _send('POST',
      '/api/warehouse/stocktakes/${Uri.encodeComponent(stocktakeId)}/$action',
      body: <String, Object?>{'reason': reason.trim()}, includeCsrf: true);
    return WarehouseStocktakeView.fromJson(_asObject(result));
  }



  Future<Map<String, dynamic>> recordQualityFinishedBoxInspection({
    required String warehouseFinishedBoxId,
    required String idempotencyKey,
    required String disposition,
    required String inspectionNotes,
  }) async {
    return _asObject(await _send('POST', '/api/quality/finished-box-inspections',
      body: <String, Object?>{
        'warehouseFinishedBoxId': warehouseFinishedBoxId,
        'idempotencyKey': idempotencyKey,
        'disposition': disposition,
        'inspectionNotes': inspectionNotes.trim(),
      }, includeCsrf: true));
  }

  Future<List<Map<String, dynamic>>> listQualityFinishedBoxInspectionsForBox(
      String warehouseFinishedBoxId) async {
    final Object? result = await _send('GET',
      '/api/quality/finished-box-inspections?warehouseFinishedBoxId='
        + Uri.encodeQueryComponent(warehouseFinishedBoxId));
    return _asObjectList(result);
  }


  Future<Map<String, dynamic>> recordQualityInwardInspection({
    required String warehouseInwardId,
    required String disposition,
    required String acceptedQuantity,
    required String inspectionNotes,
  }) async {
    return _asObject(await _send('POST', '/api/quality/inward-inspections',
      body: <String, Object?>{
        'warehouseInwardId': warehouseInwardId,
        'disposition': disposition,
        'acceptedQuantity': num.parse(acceptedQuantity),
        'inspectionNotes': inspectionNotes.trim(),
      }, includeCsrf: true));
  }


  Future<List<Map<String, dynamic>>> listQualityForms() async {
    return _asObjectList(await _send('GET', '/api/quality/forms'));
  }



  Future<List<Map<String, dynamic>>> listQualityReports({
    DateTime? reportDate,
    String? status,
    String? jobCardReference,
  }) async {
    final Map<String, String> query = <String, String>{
      if (reportDate != null) 'reportDate': _dateOnly(reportDate),
      if (status != null && status.isNotEmpty) 'status': status,
      if (jobCardReference != null && jobCardReference.trim().isNotEmpty)
        'jobCardReference': jobCardReference.trim(),
    };
    final String suffix = query.isEmpty ? '' : '?' + Uri(queryParameters: query).query;
    return _asObjectList(await _send('GET', '/api/quality/reports' + suffix));
  }



  Future<Map<String, dynamic>> submitQualityReport(Map<String, Object?> body) async {
    return _asObject(await _send('POST', '/api/quality/reports', body: body, includeCsrf: true));
  }



  Future<List<Map<String, dynamic>>> listQualitySpecialAttention({String? status}) async {
    final String suffix = status == null || status.isEmpty
        ? ''
        : '?status=' + Uri.encodeQueryComponent(status);
    return _asObjectList(await _send('GET', '/api/quality/special-attention' + suffix));
  }



  Future<Map<String, dynamic>> getQualitySpecialAttentionMonthly(int year, int month) async {
    final Object? result = await _send('GET', '/api/quality/special-attention/monthly?year=' + year.toString() + '&month=' + month.toString());
    return _asObject(result);
  }



  Future<Map<String, dynamic>> recordQualitySecondaryInspection({
    required String caseId,
    required Map<String, Object?> reportDetails,
    required String inspectorDecision,
    required String decisionReason,
  }) async {
    return _asObject(await _send(
      'POST',
      '/api/quality/special-attention/' + Uri.encodeComponent(caseId) + '/secondary-inspections',
      body: <String, Object?>{
        'reportDetails': reportDetails,
        'inspectorDecision': inspectorDecision,
        'decisionReason': decisionReason,
      },
      includeCsrf: true,
    ));
  }



  Future<Map<String, dynamic>> getLatestQualitySecondaryInspection(String caseId) async {
    return _asObject(await _send(
      'GET',
      '/api/quality/special-attention/' + Uri.encodeComponent(caseId) + '/secondary-inspections/latest',
    ));
  }



  Future<Map<String, dynamic>> recordQualityAdminReview({
    required String caseId,
    String? secondaryInspectionId,
    required String action,
    required String reason,
  }) async {
    return _asObject(await _send(
      'POST',
      '/api/quality/special-attention/' + Uri.encodeComponent(caseId) + '/admin-reviews',
      body: <String, Object?>{
        if (secondaryInspectionId != null) 'secondaryInspectionId': secondaryInspectionId,
        'action': action,
        'reason': reason,
      },
      includeCsrf: true,
    ));
  }



  Future<List<Map<String, dynamic>>> listQualityInstruments() async {
    return _asObjectList(await _send('GET', '/api/quality/instruments'));
  }



  Future<Map<String, dynamic>> createQualityInstrument({
    required String instrumentName,
    String? manufacturer,
    String? instrumentLocation,
  }) async {
    return _asObject(await _send(
      'POST',
      '/api/quality/instruments',
      body: <String, Object?>{
        'instrumentName': instrumentName.trim(),
        if (manufacturer != null && manufacturer.trim().isNotEmpty) 'manufacturer': manufacturer.trim(),
        if (instrumentLocation != null && instrumentLocation.trim().isNotEmpty) 'instrumentLocation': instrumentLocation.trim(),
      },
      includeCsrf: true,
    ));
  }



  Future<Map<String, dynamic>> addQualityCalibration({
    required String instrumentId,
    required String certificateNumber,
    required DateTime calibrationDate,
    required DateTime dueDate,
    DateTime? reviewDate,
  }) async {
    return _asObject(await _send(
      'POST',
      '/api/quality/instruments/' + Uri.encodeComponent(instrumentId) + '/calibrations',
      body: <String, Object?>{
        'certificateNumber': certificateNumber.trim(),
        'calibrationDate': _dateOnly(calibrationDate),
        'dueDate': _dateOnly(dueDate),
        if (reviewDate != null) 'reviewDate': _dateOnly(reviewDate),
      },
      includeCsrf: true,
    ));
  }



  Future<List<Map<String, dynamic>>> listQualityPdiReports({
    DateTime? dispatchDate, String? search,
  }) async {
    final params = <String>[];
    if (dispatchDate != null) params.add('dispatchDate=' + _dateOnly(dispatchDate));
    if (search != null && search.trim().isNotEmpty) {
      params.add('search=' + Uri.encodeQueryComponent(search.trim()));
    }
    final suffix = params.isEmpty ? '' : '?' + params.join('&');
    return _asObjectList(await _send('GET', '/api/quality/source-forms/pdi' + suffix));
  }





  Future<List<MachineView>> listProductionMachines() async {
    final Object? result = await _send('GET', '/api/production/machines');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Production machine list response was invalid.');
    return result.map((value) => MachineView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<ProductionJobCardView>> listProductionJobCards() async {
    final Object? result = await _send('GET', '/api/production/job-cards');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Production Job Card response was invalid.');
    return result.map((value) => ProductionJobCardView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<void> transferProductionBufferWip({
    required String sourceJobCardId,
    required String destinationJobCardId,
    required String quantity,
    required String unit,
    required String reason,
  }) async {
    await _send('POST',
      '/api/production/job-cards/' + Uri.encodeComponent(sourceJobCardId) + '/buffer-wip-transfers',
      body: <String, Object?>{
        'destinationJobCardId': destinationJobCardId,
        'quantity': quantity.trim(),
        'unit': unit,
        'reason': reason.trim(),
      }, includeCsrf: true);
  }

  Future<ProductionMaterialPlanView> getProductionMaterialPlan(String jobCardId) async {
    final Object? result = await _send('GET',
      '/api/production/job-cards/' + Uri.encodeComponent(jobCardId) + '/material-plan');
    return ProductionMaterialPlanView.fromJson(_asObject(result));
  }

  Future<List<ProductionMaterialIssueView>> listProductionMaterialIssues(String jobCardId) async {
    final Object? result = await _send('GET',
      '/api/production/job-cards/' + Uri.encodeComponent(jobCardId) + '/material-issues');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse material issue response was invalid.');
    return result.map((value) => ProductionMaterialIssueView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<void> acknowledgeProductionSalesOrderReview({
    required String jobCardId,
    required String reviewNote,
  }) async {
    await _send('POST',
      '/api/production/job-cards/' + Uri.encodeComponent(jobCardId) + '/sales-order-review',
      body: <String, Object?>{'reviewNote': reviewNote.trim()},
      includeCsrf: true);
  }

  Future<void> confirmProductionMaterialReady(String jobCardId) async {
    await _send('POST', '/api/production/job-cards/' + Uri.encodeComponent(jobCardId) + '/material-ready',
      body: <String, Object?>{}, includeCsrf: true);
  }

  Future<ProductionJobCardView> completeProductionJobCard(String jobCardId) async {
    final Object? result = await _send('POST',
      '/api/production/job-cards/' + Uri.encodeComponent(jobCardId) + '/complete',
      body: <String, Object?>{}, includeCsrf: true);
    return ProductionJobCardView.fromJson(_asObject(result));
  }


  Future<Map<String, dynamic>> decideProductionSalesOrderCancellation({
    required String cancellationId,
    required String decision,
    required String decisionNote,
  }) async {
    final Object? result = await _send('POST',
      '/api/production/sales-order-cancellations/' + Uri.encodeComponent(cancellationId) + '/decision',
      body: <String, Object?>{'decision': decision, 'decisionNote': decisionNote.trim()},
      includeCsrf: true);
    return _asObject(result);
  }

  Future<List<ProductionSalesOrderOption>> listProductionSalesOrders() async {
    final Object? result = await _send('GET', '/api/production/sales-orders');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Sales Order selection response was invalid.');
    }
    return result.map((value) => ProductionSalesOrderOption.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<ProductionJobCardView> createProductionJobCard({
    required String jobCardNumber,
    required String salesOrderId,
    required String plannedQuantity,
  }) async {
    final Object? result = await _send('POST', '/api/production/job-cards',
      body: <String, Object?>{
        'jobCardNumber': jobCardNumber.trim(),
        'salesOrderId': salesOrderId,
        'plannedQuantity': num.parse(plannedQuantity),
      }, includeCsrf: true);
    return ProductionJobCardView.fromJson(_asObject(result));
  }

  Future<List<DispatchShipmentView>> listDispatchShipments() async {
    final Object? result = await _send('GET', '/api/dispatch/shipments');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Dispatch shipment response was invalid.');
    return result.map((value) => DispatchShipmentView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<SalesDispatchRequestView>> listDispatchSalesRequests() async {
    final Object? result = await _send('GET', '/api/dispatch/shipments/sales-requests');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Dispatch Sales Request queue response was invalid.');
    }
    return result.map((value) => SalesDispatchRequestView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<DispatchShipmentView> createDispatchShipmentFromSalesRequest({
    required String salesDispatchRequestId,
    String? approvalReason,
  }) async {
    final Object? result = await _send('POST',
      '/api/dispatch/shipments/from-sales-request/' + Uri.encodeComponent(salesDispatchRequestId),
      body: <String, Object?>{
        if (approvalReason != null && approvalReason.trim().isNotEmpty) 'approvalReason': approvalReason.trim(),
      }, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> approveDispatchAllocatedQuantityChange({
    required String shipmentId,
    required String revisedQuantity,
    required String reason,
  }) async {
    final Object? result = await _send('PUT',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/allocated-quantity',
      body: <String, Object?>{
        'revisedQuantity': revisedQuantity.trim(),
        'reason': reason.trim(),
      }, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> assignDispatchTransport({
    required String shipmentId, required String transporterReference,
    required Map<String, String> transporterSnapshot, required String vehicleReference,
    required Map<String, String> vehicleSnapshot, required String driverReference,
    required Map<String, String> driverSnapshot,
  }) async {
    final Object? result = await _send('PUT', '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/transport',
      body: <String, Object?>{
        'transporterReference': transporterReference.trim(), 'transporterSnapshot': transporterSnapshot,
        'vehicleReference': vehicleReference.trim(), 'vehicleSnapshot': vehicleSnapshot,
        'driverReference': driverReference.trim(), 'driverSnapshot': driverSnapshot,
      }, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> recordDispatchDeliveryChallan(String shipmentId, String challanReference) async {
    final Object? result = await _send('PUT',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/delivery-challan',
      body: <String, Object?>{'challanReference': challanReference.trim()}, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> attachDispatchQualityPdi(String shipmentId, String reportId) async {
    final Object? result = await _send('PUT',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/quality-pdi',
      body: <String, Object?>{'reportId': reportId}, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> overrideDispatchQuality({
    required String shipmentId, required String inspectionType, required String reason,
  }) async {
    final Object? result = await _send('PUT',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/quality-override',
      body: <String, Object?>{'inspectionType': inspectionType, 'reason': reason.trim()}, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }


  Future<DispatchShipmentView> recordDispatchTransporterDeliveryStatus({
    required String shipmentId, required String status, String? evidenceReference, String? notes,
  }) async {
    final Object? result = await _send('PUT',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/transporter-delivery-status',
      body: <String, Object?>{
        'status': status,
        if (evidenceReference != null && evidenceReference.trim().isNotEmpty) 'evidenceReference': evidenceReference.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      }, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> markDispatchReadyToLoad(String shipmentId) async {
    final Object? result = await _send('POST',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/ready-to-load',
      body: <String, Object?>{}, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> startDispatchLoading(String shipmentId) async {
    final Object? result = await _send('POST',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/loading/start',
      body: <String, Object?>{}, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> scanDispatchBox(String shipmentId, String boxCode) async {
    final Object? result = await _send('POST',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/loading/scan-box',
      body: <String, Object?>{'boxCode': boxCode.trim()}, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> completeDispatchFactoryExit(String shipmentId) async {
    final Object? result = await _send('POST',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/factory-exit',
      body: <String, Object?>{}, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<DispatchShipmentView> cancelDispatchShipment({
    required String shipmentId, String? salesCancellationReference, String? approvalReason,
  }) async {
    final Object? result = await _send('PUT',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/cancel',
      body: <String, Object?>{
        if (salesCancellationReference != null && salesCancellationReference.trim().isNotEmpty)
          'salesCancellationReference': salesCancellationReference.trim(),
        if (approvalReason != null && approvalReason.trim().isNotEmpty) 'approvalReason': approvalReason.trim(),
      }, includeCsrf: true);
    return DispatchShipmentView.fromJson(_asObject(result));
  }

  Future<List<WarehouseAllocatedBoxView>> listDispatchAllocatedBoxes(String shipmentId) async {
    final Object? result = await _send('GET',
      '/api/dispatch/shipments/' + Uri.encodeComponent(shipmentId) + '/warehouse-allocation/boxes');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Dispatch allocation box response was invalid.');
    return result.map((value) => WarehouseAllocatedBoxView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<Map<String, dynamic>> submitQualityPdiReport(Map<String, Object?> body) async {
    return _asObject(await _send('POST', '/api/quality/source-forms/pdi', body: body, includeCsrf: true));
  }



  Future<List<Map<String, dynamic>>> listIncomingKraftPaperReports({
    DateTime? receivedDate, String? search,
  }) async {
    final params = <String>[];
    if (receivedDate != null) params.add('receivedDate=' + _dateOnly(receivedDate));
    if (search != null && search.trim().isNotEmpty) {
      params.add('search=' + Uri.encodeQueryComponent(search.trim()));
    }
    final suffix = params.isEmpty ? '' : '?' + params.join('&');
    return _asObjectList(await _send('GET', '/api/quality/source-forms/incoming-kraft-paper' + suffix));
  }



  Future<Map<String, dynamic>> submitIncomingKraftPaperReport(Map<String, Object?> body) async {
    return _asObject(await _send('POST', '/api/quality/source-forms/incoming-kraft-paper', body: body, includeCsrf: true));
  }



  Future<Map<String, dynamic>> submitGlueInspection(Map<String, Object?> body) async {
    return _asObject(await _send('POST', '/api/quality/glue-inspections', body: body, includeCsrf: true));
  }



  Future<List<Map<String, dynamic>>> listGlueInspections({DateTime? reportDate}) async {
    final String suffix = reportDate == null ? '' : '?reportDate=' + _dateOnly(reportDate);
    return _asObjectList(await _send('GET', '/api/quality/glue-inspections' + suffix));
  }



  Future<Map<String, dynamic>> getGlueInspection(String reportId) async {
    return _asObject(await _send('GET', '/api/quality/glue-inspections/' + Uri.encodeComponent(reportId)));
  }



  static List<Map<String, dynamic>> _asObjectList(Object? value) {
    if (value is List) {
      return value.map((item) => _asObject(item)).toList(growable: false);
    }
    throw const ApiException(null, 'The factory API list response was invalid.');
  }



  Future<List<PurchaseSupplier>> listPurchaseSuppliers() async {
    final Object? result = await _send('GET', '/api/purchases/suppliers');
    if (result is! List<dynamic>) throw const ApiException(null, 'The supplier response was invalid.');
    return result.map((value) => PurchaseSupplier.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<PurchaseSupplier> createPurchaseSupplier({
    required String code, required String name, String? contactPerson,
    String? phone, String? email, String? address, String? notes,
  }) async {
    final Object? result = await _send('POST', '/api/purchases/suppliers',
      body: <String, Object?>{
        'code': code.trim(), 'name': name.trim(),
        if (contactPerson != null && contactPerson.trim().isNotEmpty) 'contactPerson': contactPerson.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'active': true,
      }, includeCsrf: true);
    return PurchaseSupplier.fromJson(_asObject(result));
  }



  Future<PurchaseSupplier> updatePurchaseSupplier({
    required String id, required String code, required String name, required bool active,
    String? contactPerson, String? phone, String? email, String? address, String? notes,
  }) async {
    final Object? result = await _send('PUT', '/api/purchases/suppliers/\${Uri.encodeComponent(id)}',
      body: <String, Object?>{
        'code': code.trim(), 'name': name.trim(), 'active': active,
        if (contactPerson != null && contactPerson.trim().isNotEmpty) 'contactPerson': contactPerson.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      }, includeCsrf: true);
    return PurchaseSupplier.fromJson(_asObject(result));
  }



  Future<List<PurchaseOrder>> listPurchaseOrders() async {
    final Object? result = await _send('GET', '/api/purchases/orders');
    if (result is! List<dynamic>) throw const ApiException(null, 'The purchase-order response was invalid.');
    return result.map((value) => PurchaseOrder.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<PurchaseOrder> getPurchaseOrder(String id) async {
    final Object? result = await _send('GET', '/api/purchases/orders/\${Uri.encodeComponent(id)}');
    return PurchaseOrder.fromJson(_asObject(result));
  }



  Future<PurchaseOrder> createPurchaseOrder({
    required String supplierId,
    required DateTime orderDate,
    DateTime? expectedDeliveryDate,
    String? notes,
    required List<Map<String, Object?>> lines,
  }) async {
    final Object? result = await _send('POST', '/api/purchases/orders',
      body: <String, Object?>{
        'supplierId': supplierId,
        'orderDate': _dateOnly(orderDate),
        if (expectedDeliveryDate != null) 'expectedDeliveryDate': _dateOnly(expectedDeliveryDate),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'lines': lines,
      }, includeCsrf: true);
    return PurchaseOrder.fromJson(_asObject(result));
  }



  Future<List<GoodsReceipt>> listGoodsReceipts({String? purchaseOrderId}) async {
    final String query = purchaseOrderId == null
        ? ''
        : '?purchaseOrderId=\${Uri.encodeQueryComponent(purchaseOrderId)}';
    final Object? result = await _send('GET', '/api/purchases/receipts$query');
    if (result is! List<dynamic>) throw const ApiException(null, 'The goods-receipt response was invalid.');
    return result.map((value) => GoodsReceipt.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }



  Future<GoodsReceipt> getGoodsReceipt(String id) async {
    final Object? result = await _send('GET', '/api/purchases/receipts/\${Uri.encodeComponent(id)}');
    return GoodsReceipt.fromJson(_asObject(result));
  }



  Future<GoodsReceipt> createGoodsReceipt({
    required String purchaseOrderId,
    required DateTime receiptDate,
    String? supplierDocumentNumber,
    String? notes,
    required List<Map<String, Object?>> lines,
  }) async {
    final Object? result = await _send('POST', '/api/purchases/receipts',
      body: <String, Object?>{
        'purchaseOrderId': purchaseOrderId,
        'receiptDate': _dateOnly(receiptDate),
        if (supplierDocumentNumber != null && supplierDocumentNumber.trim().isNotEmpty)
          'supplierDocumentNumber': supplierDocumentNumber.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'lines': lines,
      }, includeCsrf: true);
    return GoodsReceipt.fromJson(_asObject(result));
  }



  Future<List<SalesCustomer>> listSalesCustomers({
    required String category,
    bool? active,
    String query = '',
  }) async {
    final Map<String, String> parameters = <String, String>{'category': category};
    if (active != null) parameters['active'] = active.toString();
    if (query.trim().isNotEmpty) parameters['q'] = query.trim();
    final String path = '/api/sales/customers?${Uri(queryParameters: parameters).query}';
    final Object? result = await _send('GET', path);
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Sales customer response was invalid.');
    }
    return result
        .map((value) => SalesCustomer.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
  }



  Future<SalesCustomer> createSalesCustomer({
    required String name,
    required String category,
  }) async {
    final Object? result = await _send(
      'POST',
      '/api/sales/customers',
      body: <String, Object?>{'name': name.trim(), 'category': category},
      includeCsrf: true,
    );
    return SalesCustomer.fromJson(_asObject(result));
  }



  Future<SalesCustomer> updateSalesCustomer({
    required String customerId,
    required String name,
    required String category,
    required int version,
  }) async {
    final Object? result = await _send(
      'PUT',
      '/api/sales/customers/' + Uri.encodeComponent(customerId),
      body: <String, Object?>{
        'name': name.trim(),
        'category': category,
        'version': version,
      },
      includeCsrf: true,
    );
    return SalesCustomer.fromJson(_asObject(result));
  }



  Future<SalesCustomer> setSalesCustomerActive({
    required String customerId,
    required bool active,
    required int version,
    String? reason,
  }) async {
    final Object? result = await _send(
      'PATCH',
      '/api/sales/customers/' + Uri.encodeComponent(customerId) + '/active',
      body: <String, Object?>{
        'active': active,
        'version': version,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      includeCsrf: true,
    );
    return SalesCustomer.fromJson(_asObject(result));
  }



  Future<List<BoxSpecification>> listBoxSpecifications({bool? active, String query = ''}) async {
    final Map<String, String> parameters = <String, String>{};
    if (active != null) parameters['active'] = active.toString();
    if (query.trim().isNotEmpty) parameters['q'] = query.trim();
    final String suffix = parameters.isEmpty ? '' : '?${Uri(queryParameters: parameters).query}';
    final Object? result = await _send('GET', '/api/sales/box-specifications$suffix');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Box Specification list response was invalid.');
    }
    return result.map((value) => BoxSpecification.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
  }

  Future<BoxSpecification> createBoxSpecification({
    required String specificationCode,
    required String name,
    required Map<String, dynamic> attributes,
    String? changeReason,
  }) async {
    final Object? result = await _send('POST', '/api/sales/box-specifications',
      body: <String, Object?>{
        'specificationCode': specificationCode.trim(),
        'name': name.trim(),
        'attributes': attributes,
        if (changeReason != null && changeReason.trim().isNotEmpty) 'changeReason': changeReason.trim(),
      }, includeCsrf: true);
    return BoxSpecification.fromJson(_asObject(result));
  }

  Future<BoxSpecification> addBoxSpecificationVersion({
    required String specificationId,
    required Map<String, dynamic> attributes,
    required String changeReason,
    required int version,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/box-specifications/${Uri.encodeComponent(specificationId)}/versions',
      body: <String, Object?>{
        'attributes': attributes,
        'changeReason': changeReason.trim(),
        'version': version,
      }, includeCsrf: true);
    return BoxSpecification.fromJson(_asObject(result));
  }

  Future<void> updateBoxSpecificationProductionMapping({
    required String specificationId,
    required String finishedGoodItemId,
    required List<Map<String, Object?>> billOfMaterials,
    required String changeReason,
  }) async {
    await _send('POST',
      '/api/sales/box-specifications/' + Uri.encodeComponent(specificationId) + '/production-mapping',
      body: <String, Object?>{
        'finishedGoodItemId': finishedGoodItemId,
        'billOfMaterials': billOfMaterials,
        'changeReason': changeReason.trim(),
      }, includeCsrf: true);
  }

  Future<List<BoxSpecificationVersion>> listBoxSpecificationVersions(String specificationId) async {
    final Object? result = await _send('GET',
      '/api/sales/box-specifications/${Uri.encodeComponent(specificationId)}/versions');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Box Specification history response was invalid.');
    }
    return result.map((value) => BoxSpecificationVersion.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
  }

  Future<List<SalesOrder>> listSalesOrders({String? group, String? status, String? customerId}) async {
    final Map<String, String> parameters = <String, String>{
      if (group != null && group.isNotEmpty) 'group': group,
      if (status != null && status.isNotEmpty) 'status': status,
      if (customerId != null && customerId.isNotEmpty) 'customerId': customerId,
    };
    final String suffix = parameters.isEmpty ? '' : '?${Uri(queryParameters: parameters).query}';
    final Object? result = await _send('GET', '/api/sales/orders$suffix');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Sales Order list response was invalid.');
    }
    return result.map((value) => SalesOrder.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
  }

  Future<SalesOrder> createSalesOrder({
    required String salesOrderNumber,
    required String customerId,
    required String salesGroup,
    required String boxSpecificationVersionId,
    required String quantity,
    required String quantityUnitId,
    required String dueDate,
    String? notes,
  }) async {
    final Object? result = await _send('POST', '/api/sales/orders',
      body: <String, Object?>{
        'salesOrderNumber': salesOrderNumber.trim(),
        'customerId': customerId,
        'salesGroup': salesGroup,
        'boxSpecificationVersionId': boxSpecificationVersionId,
        'quantity': quantity.trim(),
        'quantityUnitId': quantityUnitId,
        'dueDate': dueDate,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      }, includeCsrf: true);
    return SalesOrder.fromJson(_asObject(result));
  }

  Future<SalesOrder> amendSalesOrder({
    required String orderId,
    required int version,
    required String changeReason,
    String? quantity,
    String? boxSpecificationVersionId,
    String? dueDate,
    String? notes,
  }) async {
    final Object? result = await _send('PUT', '/api/sales/orders/${Uri.encodeComponent(orderId)}',
      body: <String, Object?>{
        'version': version,
        'changeReason': changeReason.trim(),
        if (quantity != null && quantity.trim().isNotEmpty) 'quantity': quantity.trim(),
        if (boxSpecificationVersionId != null && boxSpecificationVersionId.isNotEmpty) 'boxSpecificationVersionId': boxSpecificationVersionId,
        if (dueDate != null && dueDate.isNotEmpty) 'dueDate': dueDate,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      }, includeCsrf: true);
    return SalesOrder.fromJson(_asObject(result));
  }

  Future<Map<String, dynamic>> cancelSalesOrder({
    required String salesOrderId,
    required String reason,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId) + '/cancel',
      body: <String, Object?>{'reason': reason.trim()},
      includeCsrf: true);
    return _asObject(result);
  }

  Future<List<SalesDispatchRequestView>> listSalesDispatchRequests(String salesOrderId) async {
    final Object? result = await _send('GET',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId) + '/dispatch-requests');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Sales Dispatch Request response was invalid.');
    }
    return result.map((value) => SalesDispatchRequestView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<SalesDispatchRequestView> createSalesDispatchRequest({
    required String salesOrderId,
    required String plannedShipmentQuantity,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId) + '/dispatch-requests',
      body: <String, Object?>{'plannedShipmentQuantity': num.parse(plannedShipmentQuantity)},
      includeCsrf: true);
    return SalesDispatchRequestView.fromJson(_asObject(result));
  }

  Future<SalesDispatchRequestView> cancelSalesDispatchRequest({
    required String salesOrderId,
    required String requestId,
    required String cancellationReference,
    required String reason,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId)
        + '/dispatch-requests/' + Uri.encodeComponent(requestId) + '/cancel',
      body: <String, Object?>{
        'cancellationReference': cancellationReference.trim(),
        'reason': reason.trim(),
      }, includeCsrf: true);
    return SalesDispatchRequestView.fromJson(_asObject(result));
  }

  Future<SalesDeliveryConfirmation> getSalesDeliveryConfirmation({
    required String salesOrderId,
    required String requestId,
  }) async {
    final Object? result = await _send('GET',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId)
        + '/dispatch-requests/' + Uri.encodeComponent(requestId) + '/delivery-confirmation');
    return SalesDeliveryConfirmation.fromJson(_asObject(result));
  }

  Future<SalesDeliveryConfirmation> confirmSalesDelivery({
    required String salesOrderId,
    required String requestId,
    required String outcome,
    required String deliveredQuantity,
    required String customerConfirmer,
    String? evidenceReference,
    String? customerFindings,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId)
        + '/dispatch-requests/' + Uri.encodeComponent(requestId) + '/delivery-confirmation',
      body: <String, Object?>{
        'outcome': outcome,
        'deliveredQuantity': num.parse(deliveredQuantity),
        'customerConfirmer': customerConfirmer.trim(),
        if (evidenceReference != null && evidenceReference.trim().isNotEmpty)
          'evidenceReference': evidenceReference.trim(),
        if (customerFindings != null && customerFindings.trim().isNotEmpty)
          'customerFindings': customerFindings.trim(),
      }, includeCsrf: true);
    return SalesDeliveryConfirmation.fromJson(_asObject(result));
  }

  Future<SalesDeliveryConfirmation> resolveSalesDeliveryDiscrepancy({
    required String salesOrderId,
    required String requestId,
    required String disposition,
    required String accountedQuantity,
    required String reason,
    String? reviewedEvidenceReference,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId)
        + '/dispatch-requests/' + Uri.encodeComponent(requestId) + '/delivery-resolution',
      body: <String, Object?>{
        'disposition': disposition.trim(),
        'accountedQuantity': num.parse(accountedQuantity),
        'reason': reason.trim(),
        if (reviewedEvidenceReference != null && reviewedEvidenceReference.trim().isNotEmpty)
          'reviewedEvidenceReference': reviewedEvidenceReference.trim(),
      }, includeCsrf: true);
    return SalesDeliveryConfirmation.fromJson(_asObject(result));
  }


  Future<List<SalesCustomerReturn>> listSalesCustomerReturns(String salesOrderId) async {
    final Object? result = await _send('GET',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId) + '/customer-returns');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Sales customer-return response was invalid.');
    return result.map((value) => SalesCustomerReturn.fromJson(Map<String, dynamic>.from(value as Map)))
      .toList(growable: false);
  }

  Future<SalesCustomerReturn> reportSalesCustomerReturn({
    required String salesOrderId, required String requestId,
    required String requestedQuantity, required String customerFindings,
    String? evidenceReference,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId)
        + '/dispatch-requests/' + Uri.encodeComponent(requestId) + '/customer-returns',
      body: <String, Object?>{
        'requestedQuantity': num.parse(requestedQuantity),
        'customerFindings': customerFindings.trim(),
        if (evidenceReference != null && evidenceReference.trim().isNotEmpty)
          'evidenceReference': evidenceReference.trim(),
      }, includeCsrf: true);
    return SalesCustomerReturn.fromJson(_asObject(result));
  }

  Future<SalesCustomerReturn> resolveSalesCustomerReturn({
    required String salesOrderId, required String returnId,
    required String disposition, required String accountedQuantity,
    required String reason, String? reviewedEvidenceReference,
  }) async {
    final Object? result = await _send('POST',
      '/api/sales/orders/' + Uri.encodeComponent(salesOrderId)
        + '/customer-returns/' + Uri.encodeComponent(returnId) + '/resolution',
      body: <String, Object?>{
        'disposition': disposition,
        'accountedQuantity': num.parse(accountedQuantity),
        'reason': reason.trim(),
        if (reviewedEvidenceReference != null && reviewedEvidenceReference.trim().isNotEmpty)
          'reviewedEvidenceReference': reviewedEvidenceReference.trim(),
      }, includeCsrf: true);
    return SalesCustomerReturn.fromJson(_asObject(result));
  }

  Future<List<WarehouseCustomerReturnReceipt>> receiveWarehouseCustomerReturn({
    required String returnId, required String dispatchShipmentId,
    required List<String> boxCodes,
  }) async {
    final Object? result = await _send('POST',
      '/api/warehouse/customer-returns/' + Uri.encodeComponent(returnId) + '/receipts',
      body: <String, Object?>{'dispatchShipmentId': dispatchShipmentId, 'boxCodes': boxCodes},
      includeCsrf: true);
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse return receipt response was invalid.');
    return result.map((value) => WarehouseCustomerReturnReceipt.fromJson(Map<String, dynamic>.from(value as Map)))
      .toList(growable: false);
  }

  Future<List<WarehouseCustomerReturnReceipt>> listWarehouseCustomerReturnReceipts(String returnId) async {
    final Object? result = await _send('GET',
      '/api/warehouse/customer-returns/' + Uri.encodeComponent(returnId) + '/receipts');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse return receipt list was invalid.');
    return result.map((value) => WarehouseCustomerReturnReceipt.fromJson(Map<String, dynamic>.from(value as Map)))
      .toList(growable: false);
  }

  Future<List<WarehouseCustomerReturnQualityItem>> listPendingCustomerReturnQuality() async {
    final Object? result = await _send('GET', '/api/quality/customer-return-inspections/pending');
    if (result is! List<dynamic>) throw const ApiException(null, 'The pending customer-return Quality list was invalid.');
    return result.map((value) => WarehouseCustomerReturnQualityItem.fromJson(Map<String, dynamic>.from(value as Map)))
      .toList(growable: false);
  }

  Future<List<WarehouseCustomerReturnQueueItem>> listWarehouseCustomerReturns() async {
    final Object? result = await _send('GET', '/api/warehouse/customer-returns');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse customer-return queue was invalid.');
    return result.map((value) => WarehouseCustomerReturnQueueItem.fromJson(Map<String, dynamic>.from(value as Map)))
      .toList(growable: false);
  }

  Future<QualityCustomerReturnInspection> inspectCustomerReturn({
    required String receiptId, required String idempotencyKey,
    required String disposition, required String inspectionNotes,
  }) async {
    final Object? result = await _send('POST', '/api/quality/customer-return-inspections',
      body: <String, Object?>{
        'warehouseCustomerReturnReceiptId': receiptId,
        'idempotencyKey': idempotencyKey,
        'disposition': disposition,
        'inspectionNotes': inspectionNotes.trim(),
      }, includeCsrf: true);
    return QualityCustomerReturnInspection.fromJson(_asObject(result));
  }

  Future<List<SalesOrderVersion>> listSalesOrderVersions(String orderId) async {
    final Object? result = await _send('GET', '/api/sales/orders/${Uri.encodeComponent(orderId)}/versions');
    if (result is! List<dynamic>) {
      throw const ApiException(null, 'The Sales Order history response was invalid.');
    }
    return result.map((value) => SalesOrderVersion.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList(growable: false);
  }

  Future<AdminDashboardActivityFeed> getAdminDashboardActivity({int limit = 20}) async {
    final int boundedLimit = limit.clamp(1, 50).toInt();
    final Object? result = await _send(
      'GET',
      '/api/admin/dashboard/activity?limit=$boundedLimit',
    );
    return AdminDashboardActivityFeed.fromJson(_asObject(result));
  }



  Future<AdminAuditSearchPage> searchAdminAuditEvents({
    String? action,
    String? entityType,
    String? entityId,
    String? actor,
    DateTime? from,
    DateTime? to,
    int page = 0,
    int size = 20,
  }) async {
    final Map<String, String> query = <String, String>{
      'page': page.toString(),
      'size': size.clamp(1, 100).toString(),
      if (action != null && action.trim().isNotEmpty) 'action': action.trim(),
      if (entityType != null && entityType.trim().isNotEmpty) 'entityType': entityType.trim(),
      if (entityId != null && entityId.trim().isNotEmpty) 'entityId': entityId.trim(),
      if (actor != null && actor.trim().isNotEmpty) 'actor': actor.trim(),
      if (from != null) 'from': from.toUtc().toIso8601String(),
      if (to != null) 'to': to.toUtc().toIso8601String(),
    };
    final Uri requestUri = Uri(path: '/api/admin/audit/events', queryParameters: query);
    final Object? result = await _send('GET', '${requestUri.path}?${requestUri.query}');
    return AdminAuditSearchPage.fromJson(_asObject(result));
  }


/// POC client for the backend's JSESSIONID + CookieCsrfTokenRepository flow.
/// Session cookies and CSRF state are kept in OS-backed secure storage only.

  ErpApiClient({SecureValueStore? secureStore, HttpClient Function()? httpClientFactory})
      : _secureStore = secureStore ?? FlutterSecureValueStore(),
        _httpClient = (httpClientFactory ?? HttpClient.new)();

  static const String _sessionStorageKey = 'factory_erp_poc_api_session_v1';
  static const String _baseUrlStorageKey = 'factory_erp_poc_api_base_url_v1';
  final SecureValueStore _secureStore;
  final HttpClient _httpClient;
  final Map<String, String> _cookies = <String, String>{};
  String _baseUrl = '';
  String? _csrfToken;
  Uri? _baseUri;

  String get baseUrl => _baseUrl;
  bool get hasSession => _cookies.containsKey('JSESSIONID');

  Future<void> initialize({String? fallbackBaseUrl}) async {
    final String? savedBaseUrl = await _secureStore.read(_baseUrlStorageKey);
    final String initialBaseUrl = savedBaseUrl ?? fallbackBaseUrl ?? (Platform.isAndroid ? '' : 'http://127.0.0.1:8080');
    if (initialBaseUrl.trim().isNotEmpty) {
      _baseUri = _parseBaseUrl(initialBaseUrl);
      _baseUrl = _baseUri.toString().replaceFirst(RegExp(r'/$'), '');
    }
    final String? savedSession = await _secureStore.read(_sessionStorageKey);
    if (savedSession == null || savedSession.isEmpty) return;
    try {
      final Map<String, dynamic> session = Map<String, dynamic>.from(jsonDecode(savedSession) as Map);
      final Map<String, dynamic> cookieJson = Map<String, dynamic>.from(session['cookies'] as Map? ?? const {});
      for (final MapEntry<String, dynamic> entry in cookieJson.entries) {
        if (_isSupportedCookie(entry.key) && entry.value is String) _cookies[entry.key] = entry.value as String;
      }
      final Object? csrf = session['csrfToken'];
      if (csrf is String && csrf.isNotEmpty) _csrfToken = csrf;
    } on Object {
      await clearSession();
    }
  }

  Future<void> setBaseUrl(String value) async {
    final Uri next = _parseBaseUrl(value);
    if (_baseUri != null && _baseUri!.origin != next.origin) await clearSession();
    _baseUri = next;
    _baseUrl = next.toString().replaceFirst(RegExp(r'/$'), '');
    await _secureStore.write(_baseUrlStorageKey, _baseUrl);
  }

  Future<AccountSummary> login({required String username, required String password}) async {
    if (_baseUri == null) throw const ApiException(null, 'Enter the address of the factory API before signing in.');
    await _fetchCsrfToken();
    final Object? result = await _send('POST', '/api/auth/login',
      body: <String, Object?>{'username': username.trim(), 'password': password}, includeCsrf: true);
    return AccountSummary.fromJson(_asObject(result));
  }

  Future<AccountSummary> currentUser() async {
    final Object? result = await _send('GET', '/api/auth/me');
    return AccountSummary.fromJson(_asObject(result));
  }

  Future<AccountSummary> changePassword({required String currentPassword, required String newPassword}) async {
    final Object? result = await _send('POST', '/api/auth/change-password',
      body: <String, Object?>{'currentPassword': currentPassword, 'newPassword': newPassword}, includeCsrf: true);
    return AccountSummary.fromJson(_asObject(result));
  }

  Future<List<EmployeeProfile>> listEmployees({String query = '', bool archived = false}) async {
    final String encodedQuery = Uri.encodeQueryComponent(query.trim());
    final String path = '/api/employees?archived=$archived' +
        (query.trim().isEmpty ? '' : '&q=$encodedQuery');
    final Object? result = await _send('GET', path);
    if (result is! List<dynamic>) throw const ApiException(null, 'The employee list response was invalid.');
    return result.map((value) => EmployeeProfile.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<EmployeeProfile> getMyEmployeeProfile() async {
    final Object? result = await _send('GET', '/api/employees/me');
    return EmployeeProfile.fromJson(_asObject(result));
  }

  Future<EmployeeProfile> getEmployeeProfile(String employeeId) async {
    final Object? result = await _send('GET', '/api/employees/' + Uri.encodeComponent(employeeId));
    return EmployeeProfile.fromJson(_asObject(result));
  }

  Future<List<DepartmentOption>> listDepartments() async {
    final Object? result = await _send('GET', '/api/departments');
    if (result is! List<dynamic>) throw const ApiException(null, 'The department response was invalid.');
    return result.map((value) => DepartmentOption.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<EmployeeProfile> createEmployee({
    required String fullName,
    required String designation,
    required String departmentCode,
    required DateTime joiningDate,
    String? address,
    String? phone,
    String? email,
    double? dailyWage,
    DateTime? dailyRateEffectiveFrom,
  }) async {
    final Map<String, Object?> body = <String, Object?>{
      'fullName': fullName.trim(),
      'designation': designation.trim(),
      'departmentCode': departmentCode,
      'joiningDate': _dateOnly(joiningDate),
      if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (dailyWage != null) 'dailyWage': dailyWage,
      if (dailyRateEffectiveFrom != null) 'dailyRateEffectiveFrom': _dateOnly(dailyRateEffectiveFrom),
    };
    final Object? result = await _send('POST', '/api/employees', body: body, includeCsrf: true);
    return EmployeeProfile.fromJson(_asObject(result));
  }

  Future<EmployeeProfile> updateEmployee({
    required String employeeId,
    required String fullName,
    required String designation,
    required String departmentCode,
    required DateTime joiningDate,
    String? address,
    String? phone,
    String? email,
    double? dailyWage,
    DateTime? dailyRateEffectiveFrom,
  }) async {
    final Map<String, Object?> body = <String, Object?>{
      'fullName': fullName.trim(),
      'designation': designation.trim(),
      'departmentCode': departmentCode,
      'joiningDate': _dateOnly(joiningDate),
      if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (dailyWage != null) 'dailyWage': dailyWage,
      if (dailyRateEffectiveFrom != null) 'dailyRateEffectiveFrom': _dateOnly(dailyRateEffectiveFrom),
    };
    final Object? result = await _send(
      'PUT',
      '/api/employees/' + Uri.encodeComponent(employeeId),
      body: body,
      includeCsrf: true,
    );
    return EmployeeProfile.fromJson(_asObject(result));
  }

  Future<void> archiveEmployee(String employeeId, {String? reason}) async {
    await _send(
      'POST',
      '/api/employees/' + Uri.encodeComponent(employeeId) + '/archive',
      body: reason == null || reason.trim().isEmpty ? null : <String, Object?>{'reason': reason.trim()},
      includeCsrf: true,
    );
  }

  Future<EmployeeProfile> restoreEmployee(String employeeId, {String? reason}) async {
    final Object? result = await _send(
      'POST',
      '/api/employees/' + Uri.encodeComponent(employeeId) + '/restore',
      body: reason == null || reason.trim().isEmpty ? null : <String, Object?>{'reason': reason.trim()},
      includeCsrf: true,
    );
    return EmployeeProfile.fromJson(_asObject(result));
  }

  Future<List<AccountRoleOption>> listAssignableAccountRoles() async {
    final Object? result = await _send('GET', '/api/accounts/roles');
    if (result is! List<dynamic>) throw const ApiException(null, 'The account role response was invalid.');
    return result.map((value) => AccountRoleOption.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<AccountView> setAccountRole({required String accountId, required String roleCode}) async {
    final Object? result = await _send('PATCH',
      '/api/accounts/' + Uri.encodeComponent(accountId) + '/role',
      body: <String, Object?>{'roleCode': roleCode}, includeCsrf: true);
    return AccountView.fromJson(_asObject(result));
  }

  Future<List<AccountView>> listAccounts() async {
    final Object? result = await _send('GET', '/api/accounts');
    if (result is! List<dynamic>) throw const ApiException(null, 'The account response was invalid.');
    return result.map((value) => AccountView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<AccountView> createEmployeeAccount({
    required String employeeId,
    required String username,
    required String initialPassword,
  }) async {
    final Object? result = await _send(
      'POST',
      '/api/accounts',
      body: <String, Object?>{
        'employeeId': employeeId,
        'username': username.trim(),
        'roleCode': 'EMPLOYEE',
        'initialPassword': initialPassword,
      },
      includeCsrf: true,
    );
    return AccountView.fromJson(_asObject(result));
  }

  Future<AccountView> setAccountEnabled(String accountId, bool enabled) async {
    final Object? result = await _send(
      'PATCH',
      '/api/accounts/' + Uri.encodeComponent(accountId) + '/enabled',
      body: <String, Object?>{'enabled': enabled},
      includeCsrf: true,
    );
    return AccountView.fromJson(_asObject(result));
  }

  Future<AccountView> resetAccountPassword({
    required String accountId,
    required String newPassword,
  }) async {
    final Object? result = await _send(
      'POST',
      '/api/accounts/' + Uri.encodeComponent(accountId) + '/reset-password',
      body: <String, Object?>{'newPassword': newPassword},
      includeCsrf: true,
    );
    return AccountView.fromJson(_asObject(result));
  }

  Future<EmployeeQr> issueEmployeeQr(String employeeId) async {
    final Object? result = await _send(
      'POST',
      '/api/employees/' + Uri.encodeComponent(employeeId) + '/qr',
      includeCsrf: true,
    );
    return EmployeeQr.fromJson(_asObject(result));
  }

  Future<EmployeeQr> getEmployeeQr(String employeeId) async {
    final Object? result = await _send(
      'GET',
      '/api/employees/' + Uri.encodeComponent(employeeId) + '/qr',
    );
    return EmployeeQr.fromJson(_asObject(result));
  }

  Future<void> revokeEmployeeQr(String employeeId) async {
    await _send(
      'DELETE',
      '/api/employees/' + Uri.encodeComponent(employeeId) + '/qr',
      includeCsrf: true,
    );
  }

  Future<Map<String, dynamic>> resolveQr(String payload) async {
    final Object? result = await _send(
      'GET',
      '/api/qr/' + Uri.encodeComponent(payload),
    );
    return _asObject(result);
  }


  Future<List<EmployeeDailyRate>> listEmployeeDailyRates(String employeeId) async {
    final Object? result = await _send(
      'GET',
      '/api/employees/' + Uri.encodeComponent(employeeId) + '/daily-rates',
    );
    if (result is! List<dynamic>) throw const ApiException(null, 'The daily-rate history response was invalid.');
    return result.map((value) => EmployeeDailyRate.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<AttendanceRecord>> listAttendance(DateTime month) async {
    return _attendanceList('/api/attendance?month=${_monthOnly(month)}');
  }

  Future<List<AttendanceRecord>> myAttendance(DateTime month) async {
    return _attendanceList('/api/attendance/me?month=${_monthOnly(month)}');
  }

  Future<List<AttendanceRecord>> _attendanceList(String path) async {
    final Object? result = await _send('GET', path);
    if (result is! List<dynamic>) throw const ApiException(null, 'The attendance response was invalid.');
    return result.map((value) => AttendanceRecord.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<AttendanceRecord> recordAttendance({
    required String employeeId,
    required DateTime attendanceDate,
    required AttendanceStatus status,
    String? note,
  }) async {
    final Object? result = await _send(
      'POST',
      '/api/attendance',
      body: <String, Object?>{
        'employeeId': employeeId,
        'attendanceDate': _dateOnly(attendanceDate),
        'status': status.apiValue,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      includeCsrf: true,
    );
    return AttendanceRecord.fromJson(_asObject(result));
  }

  Future<AttendanceRecord> correctAttendance({
    required String recordId,
    required AttendanceStatus status,
    String? note,
  }) async {
    final Object? result = await _send(
      'PUT',
      '/api/attendance/' + Uri.encodeComponent(recordId),
      body: <String, Object?>{
        'status': status.apiValue,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      includeCsrf: true,
    );
    return AttendanceRecord.fromJson(_asObject(result));
  }

  Future<WagePreview> getWagePreview({
    required String employeeId,
    required DateTime month,
  }) async {
    final String query = 'employeeId=${Uri.encodeQueryComponent(employeeId)}&month=${_monthOnly(month)}';
    final Object? result = await _send('GET', '/api/wages/preview?$query');
    return WagePreview.fromJson(_asObject(result));
  }

  Future<Map<String, dynamic>> getAdminDashboardOperations() async {
    final Object? result = await _send('GET', '/api/admin/dashboard/operations');
    return _asObject(result);
  }

  Future<AdminDashboardSummary> getAdminDashboardSummary() async {
    final Object? result = await _send('GET', '/api/admin/dashboard/summary');
    return AdminDashboardSummary.fromJson(_asObject(result));
  }

  static String _monthOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}';

  static String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  Future<List<MachineView>> listMaintenanceMachines() async {
    final Object? result = await _send('GET', '/api/maintenance/machines');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Maintenance machine list response was invalid.');
    return result.map((value) => MachineView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<MaintenanceMachineRecordView> getMaintenanceMachine(String machineId) async {
    final Object? result = await _send('GET', '/api/maintenance/machines/${Uri.encodeComponent(machineId)}');
    return MaintenanceMachineRecordView.fromJson(_asObject(result));
  }

  Future<MaintenanceMachineRecordView> resolveMaintenanceMachineQr(String payload) async {
    final Object? result = await _send('GET',
      '/api/maintenance/machines/qr/${Uri.encodeComponent(payload)}');
    return MaintenanceMachineRecordView.fromJson(_asObject(result));
  }

  Future<List<MaintenancePreventiveScheduleView>> listMaintenanceMachineSchedules(String machineId) async {
    final Object? result = await _send('GET',
      '/api/maintenance/machines/${Uri.encodeComponent(machineId)}/schedules');
    if (result is! List<dynamic>) throw const ApiException(null, 'The preventive schedule response was invalid.');
    return result.map((value) => MaintenancePreventiveScheduleView.fromJson(
      Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<MaintenancePreventiveScheduleView> createMaintenanceSchedule({
    required String machineId,
    required String title,
    required int intervalDays,
    required DateTime nextDueDate,
    String? instructions,
  }) async {
    final Object? result = await _send('POST',
      '/api/maintenance/machines/${Uri.encodeComponent(machineId)}/schedules',
      body: <String, Object?>{
        'title': title.trim(),
        'intervalDays': intervalDays,
        'nextDueDate': _dateOnly(nextDueDate),
        if (instructions != null && instructions.trim().isNotEmpty) 'instructions': instructions.trim(),
      }, includeCsrf: true);
    return MaintenancePreventiveScheduleView.fromJson(_asObject(result));
  }

  Future<MaintenancePreventiveScheduleView> updateMaintenanceSchedule({
    required String scheduleId,
    required String title,
    required int intervalDays,
    required DateTime nextDueDate,
    required bool active,
    String? instructions,
  }) async {
    final Object? result = await _send('PUT',
      '/api/maintenance/schedules/${Uri.encodeComponent(scheduleId)}',
      body: <String, Object?>{
        'title': title.trim(),
        'intervalDays': intervalDays,
        'nextDueDate': _dateOnly(nextDueDate),
        'active': active,
        if (instructions != null && instructions.trim().isNotEmpty) 'instructions': instructions.trim(),
      }, includeCsrf: true);
    return MaintenancePreventiveScheduleView.fromJson(_asObject(result));
  }

  Future<MaintenancePreventiveInspectionView> recordMaintenanceInspection({
    required String scheduleId,
    required String result,
    String? notes,
  }) async {
    final Object? response = await _send('POST',
      '/api/maintenance/schedules/${Uri.encodeComponent(scheduleId)}/inspections',
      body: <String, Object?>{
        'result': result,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      }, includeCsrf: true);
    return MaintenancePreventiveInspectionView.fromJson(_asObject(response));
  }

  Future<List<MaintenanceBreakdownView>> listMaintenanceBreakdowns({
    String? status,
    String? machineReference,
  }) async {
    final query = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (machineReference != null && machineReference.trim().isNotEmpty)
        'machineReference': machineReference.trim(),
    };
    final suffix = query.isEmpty ? '' : '?'
      + query.entries.map((entry) => '${Uri.encodeQueryComponent(entry.key)}=${Uri.encodeQueryComponent(entry.value)}').join('&');
    final Object? result = await _send('GET', '/api/maintenance/breakdowns$suffix');
    if (result is! List<dynamic>) throw const ApiException(null, 'The Maintenance breakdown response was invalid.');
    return result.map((value) => MaintenanceBreakdownView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<MaintenanceBreakdownView> reportMaintenanceBreakdown({
    String? machineReference,
    String? machineId,
    required String problemDescription,
  }) async {
    final Object? result = await _send('POST', '/api/maintenance/breakdowns',
      body: <String, Object?>{
        if (machineId != null) 'machineId': machineId,
        if (machineReference != null && machineReference.trim().isNotEmpty)
          'machineReference': machineReference.trim(),
        'problemDescription': problemDescription.trim(),
      }, includeCsrf: true);
    return MaintenanceBreakdownView.fromJson(_asObject(result));
  }

  Future<MaintenanceBreakdownView> assignMaintenanceTechnician({
    required String breakdownId,
    required String technicianEmployeeId,
  }) async {
    final Object? result = await _send('POST',
      '/api/maintenance/breakdowns/${Uri.encodeComponent(breakdownId)}/assignment',
      body: <String, Object?>{'technicianEmployeeId': technicianEmployeeId},
      includeCsrf: true);
    return MaintenanceBreakdownView.fromJson(_asObject(result));
  }

  Future<MaintenanceBreakdownView> startMaintenanceRepair(String breakdownId) async {
    final Object? result = await _send('POST',
      '/api/maintenance/breakdowns/${Uri.encodeComponent(breakdownId)}/repair-start',
      includeCsrf: true);
    return MaintenanceBreakdownView.fromJson(_asObject(result));
  }

  Future<MaintenanceBreakdownView> recordMaintenanceMachineTest({
    required String breakdownId,
    required bool operational,
    String? note,
  }) async {
    final Object? result = await _send('POST',
      '/api/maintenance/breakdowns/${Uri.encodeComponent(breakdownId)}/machine-test',
      body: <String, Object?>{'operational': operational, 'note': note?.trim()},
      includeCsrf: true);
    return MaintenanceBreakdownView.fromJson(_asObject(result));
  }

  Future<List<MaintenanceAvailableReelView>> listMaintenanceAvailableSpareParts() async {
    final Object? result = await _send('GET', '/api/maintenance/breakdowns/spare-parts/available');
    if (result is! List<dynamic>) throw const ApiException(null, 'The available spare-parts response was invalid.');
    return result.map((value) => MaintenanceAvailableReelView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<MaintenanceSparePartMovementView>> listMaintenanceSparePartUsage(String breakdownId) async {
    final Object? result = await _send('GET',
      '/api/maintenance/breakdowns/${Uri.encodeComponent(breakdownId)}/spare-parts');
    if (result is! List<dynamic>) throw const ApiException(null, 'The spare-parts history response was invalid.');
    return result.map((value) => MaintenanceSparePartMovementView.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<MaintenanceSparePartMovementView> recordMaintenanceSparePartUsage({
    required String breakdownId,
    required String reelId,
    required String locationId,
    required String quantity,
    required String idempotencyKey,
    required String reason,
    String? fifoOverrideReason,
  }) async {
    final Object? result = await _send('POST',
      '/api/maintenance/breakdowns/${Uri.encodeComponent(breakdownId)}/spare-parts',
      body: <String, Object?>{
        'reelId': reelId,
        'locationId': locationId,
        'quantity': num.parse(quantity),
        'idempotencyKey': idempotencyKey,
        'reason': reason.trim(),
        'fifoOverrideReason': fifoOverrideReason?.trim(),
      }, includeCsrf: true);
    return MaintenanceSparePartMovementView.fromJson(_asObject(result));
  }

  Future<MaintenanceSparePartMovementView> reverseMaintenanceSparePartIssue({
    required String breakdownId,
    required String movementId,
    required String reason,
  }) async {
    final Map<String, dynamic> result = _asObject(await _send('POST',
      '/api/warehouse/maintenance-spare-parts/${Uri.encodeComponent(breakdownId)}/${Uri.encodeComponent(movementId)}/reverse',
      body: <String, Object?>{'reason': reason.trim()}, includeCsrf: true));
    result['movementId'] ??= result['id'];
    result['locationId'] ??= result['sourceLocationId'] ?? result['destinationLocationId'];
    return MaintenanceSparePartMovementView.fromJson(result);
  }

  Future<void> logout() async {
    try {
      await _send('POST', '/api/auth/logout', includeCsrf: true);
    } finally {
      await clearSession();
    }
  }

  Future<void> clearSession() async {
    _cookies.clear();
    _csrfToken = null;
    await _secureStore.delete(_sessionStorageKey);
  }

  void close() => _httpClient.close(force: true);

  Future<void> _fetchCsrfToken() async {
    final Object? result = await _send('GET', '/api/auth/csrf');
    final Object? token = _asObject(result)['token'];
    if (token is! String || token.isEmpty) throw const ApiException(null, 'The API did not provide a CSRF token. Check the API version.');
    _csrfToken = token;
    await _persistSession();
  }

  Future<Object?> _send(String method, String path, {Map<String, Object?>? body, bool includeCsrf = false}) async {
    final Uri? base = _baseUri;
    if (base == null) throw const ApiException(null, 'The factory API address is not set.');
    if (includeCsrf && (_csrfToken == null || _csrfToken!.isEmpty)) {
      throw const ApiException(null, 'The session security token is missing. Sign in again.');
    }
    final Uri uri = base.resolve(path.replaceFirst(RegExp(r'^/'), ''));
    try {
      final HttpClientRequest request = await _httpClient.openUrl(method, uri).timeout(const Duration(seconds: 15));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (_cookies.isNotEmpty) {
        request.headers.set(HttpHeaders.cookieHeader, _cookies.entries.map((entry) => '${entry.key}=${entry.value}').join('; '));
      }
      if (includeCsrf) request.headers.set('X-XSRF-TOKEN', _csrfToken!);
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final HttpClientResponse response = await request.close().timeout(const Duration(seconds: 15));
      for (final Cookie cookie in response.cookies) {
        if (_isSupportedCookie(cookie.name)) {
          _cookies[cookie.name] = cookie.value;
          if (cookie.name == 'XSRF-TOKEN' && _csrfToken == null) _csrfToken = cookie.value;
        }
      }
      final String responseText = await response.transform(utf8.decoder).join();
      await _persistSession();
      Object? decoded;
      if (responseText.isNotEmpty) {
        try {
          decoded = jsonDecode(responseText);
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(response.statusCode, _messageForStatus(response.statusCode));
      }
      return decoded;
    } on SocketException {
      throw const ApiException(null, 'Could not reach the factory API. Check the server address and network.');
    } on HandshakeException {
      throw const ApiException(null, 'The secure connection to the factory API could not be verified.');
    } on TimeoutException {
      throw const ApiException(null, 'The factory API did not respond within 15 seconds.');
    }
  }

  Future<void> _persistSession() async {
    if (_cookies.isEmpty && _csrfToken == null) {
      await _secureStore.delete(_sessionStorageKey);
      return;
    }
    await _secureStore.write(_sessionStorageKey, jsonEncode(<String, Object?>{'cookies': _cookies, 'csrfToken': _csrfToken}));
  }

  static bool _isSupportedCookie(String name) => name == 'JSESSIONID' || name == 'XSRF-TOKEN';

  static Map<String, dynamic> _asObject(Object? value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const ApiException(null, 'The factory API response was invalid.');
  }

  static Uri _parseBaseUrl(String value) {
    final Uri? parsed = Uri.tryParse(value.trim());
    if (parsed == null || !parsed.hasAuthority || parsed.host.isEmpty || parsed.userInfo.isNotEmpty ||
        parsed.query.isNotEmpty || parsed.fragment.isNotEmpty || (parsed.scheme != 'http' && parsed.scheme != 'https')) {
      throw const ApiException(null, 'Enter a valid API address, including http:// or https://.');
    }
    final bool loopback = parsed.host == 'localhost' || parsed.host == '::1' ||
        (InternetAddress.tryParse(parsed.host)?.isLoopback ?? false);
    if (parsed.scheme == 'http' && !loopback) {
      throw const ApiException(null, 'Use HTTPS for a network API address. Plain HTTP is allowed only for a local development server.');
    }
    final String path = parsed.path.endsWith('/') ? parsed.path : '${parsed.path}/';
    return parsed.replace(path: path);
  }

  static String _messageForStatus(int code) => switch (code) {
    400 => 'The API rejected the supplied information. Check the fields.',
    401 => 'Your session is invalid or expired. Sign in again.',
    403 => 'Your account does not have permission to perform this action.',
    404 => 'The requested record or API route was not found.',
    409 => 'The request conflicts with the current record. Refresh and review it.',
    422 => 'The API could not validate the supplied information.',
    _ => 'The factory API returned an error (HTTP $code).',
  };
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);
  final int? statusCode;
  final String message;
  @override
  String toString() => message;
}
