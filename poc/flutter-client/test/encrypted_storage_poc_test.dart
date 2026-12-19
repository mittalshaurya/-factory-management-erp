import 'dart:io';

import 'package:factory_employee_client_poc/encrypted_storage_poc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encrypted SQLite rejects unkeyed and incorrect-key reads', () async {
    final Directory temporaryDirectory =
        await Directory.systemTemp.createTemp('factory-erp-poc-');
    addTearDown(() => temporaryDirectory.delete(recursive: true));

    final File databaseFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}encrypted-poc.db',
    );

    final EncryptedStorageReport report =
        EncryptedStoragePoc.verifyDatabaseWithKey(
      databaseFile,
      'test-only-key-for-encrypted-storage-poc',
    );

    expect(report.cipherAvailable, isTrue);
    expect(report.encryptedReadWritePassed, isTrue);
    expect(report.unkeyedReadRejected, isTrue);
    expect(report.wrongKeyRejected, isTrue);
    expect(report.databaseLocationReady, isTrue);
    expect(report.keyStoredInSecureStorage, isFalse);
    expect(report.databaseChecksPassed, isTrue);
  });
}
