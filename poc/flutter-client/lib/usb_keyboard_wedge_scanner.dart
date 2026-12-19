import 'package:flutter/material.dart';

/// Receives scanner output from a USB HID keyboard-wedge QR scanner.
///
/// The scanner types the decoded value into this focused field. Configure the
/// physical scanner to send Enter/CR after each code so [TextField.onSubmitted]
/// delivers one complete payload.
class UsbKeyboardWedgeScanner extends StatefulWidget {
  const UsbKeyboardWedgeScanner({
    required this.onScan,
    super.key,
  });

  final ValueChanged<String> onScan;

  @override
  State<UsbKeyboardWedgeScanner> createState() =>
      _UsbKeyboardWedgeScannerState();
}

class _UsbKeyboardWedgeScannerState extends State<UsbKeyboardWedgeScanner> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'USB QR scan input');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit(String rawValue) {
    final String value = rawValue.trim();
    _controller.clear();

    if (value.isEmpty) {
      _focusNode.requestFocus();
      return;
    }

    widget.onScan(value);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          key: const Key('usbScanInput'),
          controller: _controller,
          focusNode: _focusNode,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          maxLines: 1,
          textInputAction: TextInputAction.done,
          onEditingComplete: () {
            // Keep focus on the scanner field after the scanner's Enter suffix.
          },
          onSubmitted: _submit,
          decoration: const InputDecoration(
            labelText: 'Scan a QR code',
            hintText: 'Focus here, then press the scanner trigger',
            prefixIcon: Icon(Icons.qr_code_scanner),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'If the scanner types into another control, click this field to '
          'restore focus. No Windows camera plugin is used.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
