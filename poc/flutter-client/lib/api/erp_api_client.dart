import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'erp_models.dart';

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

/// POC client for the backend's JSESSIONID + CookieCsrfTokenRepository flow.
/// Session cookies and CSRF state are kept in OS-backed secure storage only.
class ErpApiClient {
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
    String? category,
    String? specificationNotes,
  }) async {
    final Object? result = await _send('POST', '/api/masters/items',
      body: <String, Object?>{
        'code': code.trim(),
        'name': name.trim(),
        'baseUnitId': baseUnitId,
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
    required bool active,
    String? category,
    String? specificationNotes,
  }) async {
    final Object? result = await _send('PUT', '/api/masters/items/${Uri.encodeComponent(id)}',
      body: <String, Object?>{
        'code': code.trim(),
        'name': name.trim(),
        'baseUnitId': baseUnitId,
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

  Future<List<WarehouseStockBalance>> getWarehouseStock({
    required String itemId,
    String? locationId,
  }) async {
    final String query = '/api/warehouse/stock?itemId=${Uri.encodeQueryComponent(itemId)}' +
        (locationId == null ? '' : '&locationId=${Uri.encodeQueryComponent(locationId)}');
    final Object? result = await _send('GET', query);
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse stock response was invalid.');
    return result.map((value) => WarehouseStockBalance.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<List<WarehouseStockMovement>> listWarehouseMovements({String? itemId}) async {
    final String path = '/api/warehouse/movements' +
        (itemId == null ? '' : '?itemId=${Uri.encodeQueryComponent(itemId)}');
    final Object? result = await _send('GET', path);
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse movement response was invalid.');
    return result.map((value) => WarehouseStockMovement.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseStockMovement> issueWarehouseStock({
    required String itemId,
    required String sourceLocationId,
    required double quantityBase,
    required String sourceType,
    required String sourceId,
    required String idempotencyKey,
    required String reason,
    String? reelId,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/issues', includeCsrf: true,
      body: <String, Object?>{'itemId': itemId, 'sourceLocationId': sourceLocationId,
        'quantityBase': quantityBase, 'sourceType': sourceType, 'sourceId': sourceId,
        'idempotencyKey': idempotencyKey, 'reason': reason, if (reelId != null) 'reelId': reelId});
    return WarehouseStockMovement.fromJson(_asObject(result));
  }

  Future<WarehouseStockMovement> transferWarehouseStock({
    required String itemId,
    required String sourceLocationId,
    required String destinationLocationId,
    required double quantityBase,
    required String idempotencyKey,
    required String reason,
    String? reelId,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/transfers', includeCsrf: true,
      body: <String, Object?>{'itemId': itemId, 'sourceLocationId': sourceLocationId,
        'destinationLocationId': destinationLocationId, 'quantityBase': quantityBase,
        'idempotencyKey': idempotencyKey, 'reason': reason, if (reelId != null) 'reelId': reelId});
    return WarehouseStockMovement.fromJson(_asObject(result));
  }

  Future<WarehouseReservation> reserveWarehouseStock({
    required String itemId,
    required String locationId,
    required String sourceType,
    required String sourceId,
    required double quantityBase,
    required String idempotencyKey,
    required String reason,
    String? reelId,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/reservations', includeCsrf: true,
      body: <String, Object?>{'itemId': itemId, 'locationId': locationId, 'sourceType': sourceType,
        'sourceId': sourceId, 'quantityBase': quantityBase, 'idempotencyKey': idempotencyKey,
        'reason': reason, if (reelId != null) 'reelId': reelId});
    return WarehouseReservation.fromJson(_asObject(result));
  }

  Future<WarehouseReservation> releaseWarehouseReservation(String reservationId, {String? reason}) async {
    final Object? result = await _send('POST',
      '/api/warehouse/reservations/${Uri.encodeComponent(reservationId)}/release',
      includeCsrf: true, body: reason == null ? null : <String, Object?>{'reason': reason});
    return WarehouseReservation.fromJson(_asObject(result));
  }

  Future<WarehouseReservation> consumeWarehouseReservation(String reservationId, {String? reason}) async {
    final Object? result = await _send('POST',
      '/api/warehouse/reservations/${Uri.encodeComponent(reservationId)}/consume',
      includeCsrf: true, body: reason == null ? null : <String, Object?>{'reason': reason});
    return WarehouseReservation.fromJson(_asObject(result));
  }

  Future<WarehouseStockMovement> reverseWarehouseMovement({
    required String movementId,
    required String idempotencyKey,
    required String reason,
  }) async {
    final Object? result = await _send('POST',
      '/api/warehouse/movements/${Uri.encodeComponent(movementId)}/reverse',
      includeCsrf: true, body: <String, Object?>{'idempotencyKey': idempotencyKey, 'reason': reason});
    return WarehouseStockMovement.fromJson(_asObject(result));
  }

  Future<List<WarehouseReservation>> listWarehouseReservations({String? itemId}) async {
    final String path = '/api/warehouse/reservations' +
        (itemId == null ? '' : '?itemId=${Uri.encodeQueryComponent(itemId)}');
    final Object? result = await _send('GET', path);
    if (result is! List<dynamic>) throw const ApiException(null, 'The Warehouse reservation response was invalid.');
    return result.map((value) => WarehouseReservation.fromJson(Map<String, dynamic>.from(value as Map))).toList(growable: false);
  }

  Future<WarehouseStockMovement> adjustWarehouseStock({
    required String itemId,
    required String locationId,
    required double deltaBase,
    required String idempotencyKey,
    required String reason,
    String? reelId,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/adjustments', includeCsrf: true,
      body: <String, Object?>{'itemId': itemId, 'locationId': locationId,
        'deltaBase': deltaBase, 'idempotencyKey': idempotencyKey, 'reason': reason,
        if (reelId != null) 'reelId': reelId});
    return WarehouseStockMovement.fromJson(_asObject(result));
  }

  Future<WarehouseStocktake> createWarehouseStocktake({
    required DateTime stocktakeDate,
    required String itemId,
    required String locationId,
    required double physicalQuantityBase,
    String? reelId,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/stocktakes', includeCsrf: true,
      body: <String, Object?>{'stocktakeDate': _dateOnly(stocktakeDate),
        'lines': <Object?>[<String, Object?>{'itemId': itemId, 'locationId': locationId,
          'physicalQuantityBase': physicalQuantityBase, if (reelId != null) 'reelId': reelId}]});
    return WarehouseStocktake.fromJson(_asObject(result));
  }

  Future<WarehouseStocktake> submitWarehouseStocktake(String id) async {
    final Object? result = await _send('POST', '/api/warehouse/stocktakes/${Uri.encodeComponent(id)}/submit',
      includeCsrf: true);
    return WarehouseStocktake.fromJson(_asObject(result));
  }

  Future<WarehouseStocktake> reviewWarehouseStocktake({
    required String id,
    required bool approve,
    String? reviewNote,
  }) async {
    final Object? result = await _send('POST', '/api/warehouse/stocktakes/${Uri.encodeComponent(id)}/review',
      includeCsrf: true, body: <String, Object?>{'approve': approve, if (reviewNote != null) 'reviewNote': reviewNote});
    return WarehouseStocktake.fromJson(_asObject(result));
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
