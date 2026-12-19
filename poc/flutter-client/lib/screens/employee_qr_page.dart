import 'package:flutter/material.dart';

import '../app_localization.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../sample_employee_pdf.dart';

class EmployeeQrPage extends StatefulWidget {
  const EmployeeQrPage({required this.api, required this.employee, super.key});
  final ErpApiClient api;
  final EmployeeProfile employee;
  @override
  State<EmployeeQrPage> createState() => _EmployeeQrPageState();
}

class _EmployeeQrPageState extends State<EmployeeQrPage> {
  EmployeeQr? _qr;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final value = await widget.api.getEmployeeQr(widget.employee.id);
      if (mounted) setState(() => _qr = value);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 404) {
        setState(() => _qr = null);
      } else {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _issue() async {
    setState(() { _busy = true; _error = null; });
    try {
      final value = await widget.api.issueEmployeeQr(widget.employee.id);
      if (mounted) setState(() => _qr = value);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _revoke() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'Revoke employee QR?')),
        content: Text(tr(context, 'The current QR will stop resolving and cannot be used to identify this employee.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr(context, 'Revoke QR'))),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _busy = true);
    try {
      await widget.api.revokeEmployeeQr(widget.employee.id);
      if (mounted) setState(() => _qr = null);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _print() async {
    final qr = _qr;
    if (qr == null) return;
    setState(() => _busy = true);
    try {
      await Printing.layoutPdf(
        name: 'employee-' + widget.employee.employeeCode + '-qr.pdf',
        onLayout: (format) => SampleEmployeePdf.buildEmployee(format, widget.employee, qr.qrPayload),
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'The employee QR print preview could not be opened.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final qr = _qr;
    return Scaffold(
      appBar: AppBar(actions: <Widget>[const LanguageMenuButton()], title: Text(tr(context, 'Employee QR'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            const Icon(Icons.qr_code_2, size: 56),
                            const SizedBox(height: 12),
                            Text(widget.employee.fullName, style: Theme.of(context).textTheme.titleLarge),
                            Text(widget.employee.employeeCode),
                            const SizedBox(height: 16),
                            if (qr != null) ...[
                              Container(
                                color: Colors.white,
                                padding: const EdgeInsets.all(12),
                                child: QrImageView(
                                  data: qr.qrPayload,
                                  version: QrVersions.auto,
                                  size: 220,
                                  gapless: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(tr(context, 'Opaque identifier only. Employee access is verified by the ERP API.')),
                            ] else
                              Text(tr(context, 'No active QR is currently issued.')),
                          ],
                        ),
                      ),
                    ),
                    if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                    const SizedBox(height: 12),
                    if (qr == null)
                      FilledButton.icon(onPressed: _busy || widget.employee.employmentStatus != 'ACTIVE' ? null : _issue, icon: const Icon(Icons.qr_code_2), label: Text(tr(context, 'Issue QR')))
                    else ...[
                      FilledButton.icon(onPressed: _busy ? null : _print, icon: const Icon(Icons.print_outlined), label: Text(tr(context, 'Print employee QR'))),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(onPressed: _busy ? null : _issue, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Reissue QR'))),
                      const SizedBox(height: 8),
                      TextButton.icon(onPressed: _busy ? null : _revoke, icon: const Icon(Icons.remove_circle_outline), label: Text(tr(context, 'Revoke QR'))),
                    ],
                    if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
                  ],
                ),
              ),
            ),
    );
  }
}
