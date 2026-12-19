import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// POC-only encrypted SQLite check. No employee records or login data are
/// persisted. The database key is stored only in OS-backed secure storage.
class EncryptedStoragePoc {
  EncryptedStoragePoc._();

  static const String _storageKeyName = 'factory_erp_client_poc_sqlite_key_v1';
  static const String _databaseName = 'factory_erp_poc_encrypted_store_v1.db';
  static const String _verificationPayload = 'POC-ENCRYPTED-STORE-ROUNDTRIP';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  static Future<EncryptedStorageReport> runOnThisDevice() async {
    final Directory supportDirectory = await getApplicationSupportDirectory();
    await supportDirectory.create(recursive: true);
    final File databaseFile = File(
      '${supportDirectory.path}${Platform.pathSeparator}$_databaseName',
    );

    String? key = await _secureStorage.read(key: _storageKeyName);
    if (key == null) {
      // Do not silently create a new key if a database already exists. That
      // would make an existing encrypted POC database unreadable.
      if (await databaseFile.exists()) {
        throw StateError(
          'The POC database exists but its secure key is missing. '
          'Refusing to replace the key or overwrite the database.',
        );
      }
      key = _createRandomKey();
      await _secureStorage.write(key: _storageKeyName, value: key);
    }

    final String? persistedKey = await _secureStorage.read(key: _storageKeyName);
    if (persistedKey == null || persistedKey != key) {
      throw StateError('The POC database key could not be read back securely.');
    }

    final EncryptedStorageReport databaseReport =
        verifyDatabaseWithKey(databaseFile, key);

    return EncryptedStorageReport(
      cipherAvailable: databaseReport.cipherAvailable,
      encryptedReadWritePassed: databaseReport.encryptedReadWritePassed,
      unkeyedReadRejected: databaseReport.unkeyedReadRejected,
      wrongKeyRejected: databaseReport.wrongKeyRejected,
      keyStoredInSecureStorage: true,
      databaseLocationReady: databaseReport.databaseLocationReady,
    );
  }

  /// Exposed for automated tests using a temporary file and a test-only key.
  /// It never contacts platform secure storage.
  static EncryptedStorageReport verifyDatabaseWithKey(
    File databaseFile,
    String key,
  ) {
    if (key.isEmpty) {
      throw ArgumentError.value(key, 'key', 'Encryption key cannot be empty.');
    }

    databaseFile.parent.createSync(recursive: true);
    final sqlite.Database database = sqlite.sqlite3.open(databaseFile.path);
    bool cipherAvailable = false;
    bool encryptedReadWritePassed = false;

    try {
      // SQLite3MultipleCiphers adds this PRAGMA; upstream SQLite does not.
      cipherAvailable = database.select('PRAGMA cipher;').isNotEmpty;
      if (!cipherAvailable) {
        throw StateError(
          'SQLite3MultipleCiphers is not loaded. '
          'Check the sqlite3 build hook configuration.',
        );
      }

      database.execute("PRAGMA key = '${_escapeSqlString(key)}'");
      database.execute(
        'CREATE TABLE IF NOT EXISTS poc_verification '
        '(payload TEXT NOT NULL)',
      );
      database.execute('DELETE FROM poc_verification');
      database.execute(
        'INSERT INTO poc_verification (payload) VALUES (?)',
        <Object?>[_verificationPayload],
      );

      final rows = database.select(
        'SELECT payload FROM poc_verification',
      );
      encryptedReadWritePassed = rows.length == 1 &&
          rows.first['payload'] == _verificationPayload;
    } finally {
      database.close();
    }

    final bool unkeyedReadRejected = _readRejectedWithoutKey(databaseFile);
    final bool wrongKeyRejected = _readRejectedWithWrongKey(databaseFile);

    return EncryptedStorageReport(
      cipherAvailable: cipherAvailable,
      encryptedReadWritePassed: encryptedReadWritePassed,
      unkeyedReadRejected: unkeyedReadRejected,
      wrongKeyRejected: wrongKeyRejected,
      keyStoredInSecureStorage: false,
      databaseLocationReady: databaseFile.existsSync(),
    );
  }

  static bool _readRejectedWithoutKey(File databaseFile) {
    final sqlite.Database database = sqlite.sqlite3.open(databaseFile.path);
    try {
      database.select('SELECT payload FROM poc_verification');
      return false;
    } catch (_) {
      return true;
    } finally {
      database.close();
    }
  }

  static bool _readRejectedWithWrongKey(File databaseFile) {
    final sqlite.Database database = sqlite.sqlite3.open(databaseFile.path);
    try {
      database.execute("PRAGMA key = 'POC-WRONG-KEY-DO-NOT-USE'");
      database.select('SELECT payload FROM poc_verification');
      return false;
    } catch (_) {
      return true;
    } finally {
      database.close();
    }
  }

  static String _createRandomKey() {
    final Random random = Random.secure();
    final List<int> bytes = List<int>.generate(
      32,
      (_) => random.nextInt(256),
      growable: false,
    );
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static String _escapeSqlString(String value) =>
      value.replaceAll("'", "''");
}

class EncryptedStorageReport {
  const EncryptedStorageReport({
    required this.cipherAvailable,
    required this.encryptedReadWritePassed,
    required this.unkeyedReadRejected,
    required this.wrongKeyRejected,
    required this.keyStoredInSecureStorage,
    required this.databaseLocationReady,
  });

  final bool cipherAvailable;
  final bool encryptedReadWritePassed;
  final bool unkeyedReadRejected;
  final bool wrongKeyRejected;
  final bool keyStoredInSecureStorage;
  final bool databaseLocationReady;

  bool get databaseChecksPassed =>
      cipherAvailable &&
      encryptedReadWritePassed &&
      unkeyedReadRejected &&
      wrongKeyRejected &&
      databaseLocationReady;

  bool get passed => databaseChecksPassed && keyStoredInSecureStorage;
}
