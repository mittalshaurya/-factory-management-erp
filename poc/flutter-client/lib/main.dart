import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import 'android_camera_qr_scanner.dart';
import 'usb_keyboard_wedge_scanner.dart';
import 'poc_capabilities_panel.dart';
import 'poc_capabilities_panel.dart';

void main() {
  runApp(const FactoryClientPocApp());
}

class FactoryClientPocApp extends StatelessWidget {
  const FactoryClientPocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Factory ERP Scanner POC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF174B72)),
        useMaterial3: true,
      ),
      home: Platform.isAndroid
          ? const AndroidCameraScannerPage()
          : const WindowsUsbScannerPage(),
    );
  }
}

class WindowsUsbScannerPage extends StatefulWidget {
  const WindowsUsbScannerPage({super.key});

  @override
  State<WindowsUsbScannerPage> createState() => _WindowsUsbScannerPageState();
}

class _WindowsUsbScannerPageState extends State<WindowsUsbScannerPage> {
  final List<_ScanEntry> _scans = <_ScanEntry>[];

  void _acceptScan(String value) {
    setState(() {
      _scans.insert(0, _ScanEntry(value, DateTime.now()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Windows USB QR Scanner POC')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const _StatusCard(
                  icon: Icons.usb,
                  title: 'External USB handheld scanner',
                  message:
                      'Connect the scanner in USB HID keyboard mode. Configure its suffix as Enter / CR. Keep the scan field focused.',
                ),
                const SizedBox(height: 20),
                UsbKeyboardWedgeScanner(onScan: _acceptScan),
                const SizedBox(height: 16),
                const PocCapabilitiesPanel(),
                const SizedBox(height: 16),
                Text(
                  'Recent scans',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _ScanHistory(entries: _scans),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AndroidCameraScannerPage extends StatefulWidget {
  const AndroidCameraScannerPage({super.key});

  @override
  State<AndroidCameraScannerPage> createState() =>
      _AndroidCameraScannerPageState();
}

class _AndroidCameraScannerPageState extends State<AndroidCameraScannerPage> {
  final List<_ScanEntry> _scans = <_ScanEntry>[];

  void _acceptScan(String value) {
    setState(() {
      _scans.insert(0, _ScanEntry(value, DateTime.now()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Android Camera QR Scanner POC')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            const _StatusCard(
              icon: Icons.camera_alt_outlined,
              title: 'Android phone camera',
              message:
                  'This proof uses the phone camera. Camera permission is requested by the scanner plugin when scanning starts.',
            ),
            const SizedBox(height: 16),
            Expanded(
              flex: 3,
              child: AndroidCameraQrScanner(onScan: _acceptScan),
            ),
            const SizedBox(height: 12),
            const PocCapabilitiesPanel(),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Recent scans',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Expanded(
              flex: 2,
              child: _ScanHistory(entries: _scans),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanHistory extends StatelessWidget {
  const _ScanHistory({required this.entries});

  final List<_ScanEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(child: Text('No scans yet.'));
    }

    return ListView.separated(
      itemCount: entries.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return ListTile(
          leading: const Icon(Icons.qr_code_2),
          title: SelectableText(entry.value),
          subtitle: Text(entry.time.toLocal().toString()),
        );
      },
    );
  }
}

class _ScanEntry {
  const _ScanEntry(this.value, this.time);

  final String value;
  final DateTime time;
}
