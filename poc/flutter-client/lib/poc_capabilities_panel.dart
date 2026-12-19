import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'encrypted_storage_poc.dart';
import 'sample_employee_pdf.dart';

/// Additional, isolated POC capabilities for print preview and encrypted
/// local-storage verification. Uses demonstration data only.
class PocCapabilitiesPanel extends StatefulWidget {
  const PocCapabilitiesPanel({super.key});

  @override
  State<PocCapabilitiesPanel> createState() => _PocCapabilitiesPanelState();
}

class _PocCapabilitiesPanelState extends State<PocCapabilitiesPanel> {
  bool _printing = false;
  bool _checkingStorage = false;
  EncryptedStorageReport? _storageReport;
  String? _storageError;

  Future<void> _previewAndPrint() async {
    setState(() => _printing = true);
    try {
      await Printing.layoutPdf(
        name: 'factory-erp-poc-sample-employee.pdf',
        onLayout: SampleEmployeePdf.build,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The sample PDF preview/print action failed.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _printing = false);
      }
    }
  }

  Future<void> _verifyEncryptedStorage() async {
    setState(() {
      _checkingStorage = true;
      _storageReport = null;
      _storageError = null;
    });

    try {
      final EncryptedStorageReport report =
          await EncryptedStoragePoc.runOnThisDevice();
      if (!mounted) return;
      setState(() => _storageReport = report);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _storageError =
            'Encrypted-storage verification failed. Check the POC logs and platform support.',
      );
    } finally {
      if (mounted) {
        setState(() => _checkingStorage = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Additional proof checks',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: _printing ? null : _previewAndPrint,
                  icon: _printing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(
                    _printing ? 'Opening preview…' : 'Preview / print sample',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed:
                      _checkingStorage ? null : _verifyEncryptedStorage,
                  icon: _checkingStorage
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_outline),
                  label: Text(
                    _checkingStorage ? 'Checking storage…' : 'Check encrypted storage',
                  ),
                ),
              ],
            ),
            if (_storageReport != null) ...<Widget>[
              const SizedBox(height: 10),
              _ResultLine(
                label: 'SQLite3MultipleCiphers loaded',
                passed: _storageReport!.cipherAvailable,
              ),
              _ResultLine(
                label: 'Encrypted write/read round-trip',
                passed: _storageReport!.encryptedReadWritePassed,
              ),
              _ResultLine(
                label: 'Read without key rejected',
                passed: _storageReport!.unkeyedReadRejected,
              ),
              _ResultLine(
                label: 'Read with wrong key rejected',
                passed: _storageReport!.wrongKeyRejected,
              ),
              _ResultLine(
                label: 'Database in app-support storage',
                passed: _storageReport!.databaseLocationReady,
              ),
              _ResultLine(
                label: 'Key persisted using OS secure storage',
                passed: _storageReport!.keyStoredInSecureStorage,
              ),
              const SizedBox(height: 6),
              Text(
                _storageReport!.passed
                    ? 'Encrypted-storage POC checks passed on this device.'
                    : 'One or more encrypted-storage checks failed.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_storageError != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _storageError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Sample data only. No employee data, login credentials or production tokens are stored.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultLine extends StatelessWidget {
  const _ResultLine({required this.label, required this.passed});

  final String label;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          Icon(
            passed ? Icons.check_circle_outline : Icons.error_outline,
            size: 17,
            color: passed
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
