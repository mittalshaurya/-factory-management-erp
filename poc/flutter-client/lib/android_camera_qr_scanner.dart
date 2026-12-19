import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Android camera QR reader used by the disposable client proof.
class AndroidCameraQrScanner extends StatefulWidget {
  const AndroidCameraQrScanner({
    required this.onScan,
    super.key,
  });

  final ValueChanged<String> onScan;

  @override
  State<AndroidCameraQrScanner> createState() =>
      _AndroidCameraQrScannerState();
}

class _AndroidCameraQrScannerState extends State<AndroidCameraQrScanner> {
  late final MobileScannerController _controller;
  bool _waitingForNextScan = false;
  String? _lastPayload;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
    );
  }

  void _handleCapture(BarcodeCapture capture) {
    if (_waitingForNextScan) {
      return;
    }

    for (final Barcode barcode in capture.barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue == null || rawValue.trim().isEmpty) {
        continue;
      }

      final String value = rawValue.trim();
      setState(() {
        _waitingForNextScan = true;
        _lastPayload = value;
      });
      widget.onScan(value);
      unawaited(_controller.stop());
      break;
    }
  }

  Future<void> _scanAgain() async {
    setState(() {
      _waitingForNextScan = false;
      _lastPayload = null;
    });
    await _controller.start();
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _waitingForNextScan
                ? ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(Icons.check_circle_outline, size: 48),
                            const SizedBox(height: 12),
                            const Text('QR captured'),
                            const SizedBox(height: 8),
                            SelectableText(_lastPayload ?? ''),
                          ],
                        ),
                      ),
                    ),
                  )
                : MobileScanner(
                    controller: _controller,
                    onDetect: _handleCapture,
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _waitingForNextScan ? _scanAgain : null,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan another QR code'),
          ),
        ),
      ],
    );
  }
}
