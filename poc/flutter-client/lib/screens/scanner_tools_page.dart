import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../app_localization.dart';

import '../android_camera_qr_scanner.dart';
import '../api/erp_api_client.dart';
import '../poc_capabilities_panel.dart';
import '../usb_keyboard_wedge_scanner.dart';

class ScannerToolsPage extends StatefulWidget {
  const ScannerToolsPage({required this.api, super.key});
  final ErpApiClient api;
  @override
  State<ScannerToolsPage> createState() => _ScannerToolsPageState();
}

class _ScannerToolsPageState extends State<ScannerToolsPage> {
  final List<_ScanEntry> _scans = <_ScanEntry>[];

  Future<void> _acceptScan(String value) async {
    try {
      final resolved = await widget.api.resolveQr(value);
      if (!mounted) return;
      final String employee = resolved['fullName']?.toString() ?? 'Employee';
      final String code = resolved['employeeCode']?.toString() ?? '';
      final String department = resolved['department']?.toString() ?? '';
      setState(() => _scans.insert(0, _ScanEntry('$employee · $code · $department', DateTime.now(), true)));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _scans.insert(0, _ScanEntry(error.message, DateTime.now(), false)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _scans.insert(0, _ScanEntry('The scanned QR could not be resolved.', DateTime.now(), false)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool android = Platform.isAndroid;
    return Scaffold(
      appBar: AppBar(actions: <Widget>[const LanguageMenuButton()], title: Text(tr(context, 'QR & POC tools'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Card(
                  child: ListTile(
                    leading: Icon(android ? Icons.camera_alt_outlined : Icons.usb),
                    title: Text(android ? tr(context, 'Android phone camera') : tr(context, 'External USB handheld scanner')),
                    subtitle: Text(android
                        ? 'Camera capture is a separate Android scanning path.'
                        : 'Windows input uses a focused text field and USB HID keyboard-wedge input.'),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  flex: 3,
                  child: android
                      ? AndroidCameraQrScanner(onScan: (value) { _acceptScan(value); })
                      : Column(
                          children: <Widget>[
                            UsbKeyboardWedgeScanner(onScan: (value) { _acceptScan(value); }),
                            const SizedBox(height: 12),
                            Text(tr(context, 'The code path is implemented. Physical scanner configuration and device verification are intentionally deferred.')),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                const PocCapabilitiesPanel(),
                const SizedBox(height: 12),
                Text(tr(context, 'Recent scans'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Expanded(
                  flex: 2,
                  child: _scans.isEmpty
                      ? Center(child: Text(tr(context, 'No scans in this session.')))
                      : ListView.separated(
                          itemCount: _scans.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final _ScanEntry entry = _scans[index];
                            return ListTile(
                              leading: Icon(entry.resolved ? Icons.verified_outlined : Icons.error_outline),
                              title: Text(entry.message),
                              subtitle: Text(entry.time.toLocal().toString()),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanEntry {
  const _ScanEntry(this.message, this.time, this.resolved);
  final String message;
  final DateTime time;
  final bool resolved;
}
