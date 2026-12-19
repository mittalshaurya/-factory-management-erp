import 'package:flutter/material.dart';

import '../app_localization.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import 'admin_pages.dart';
import 'attendance_pages.dart';
import 'employee_qr_page.dart';

class EmployeeDirectoryPage extends StatefulWidget {
  const EmployeeDirectoryPage({required this.api, required this.canWrite, required this.canManageQr, this.canPreviewWage = false, super.key});
  final ErpApiClient api;
  final bool canWrite;
  final bool canManageQr;
  final bool canPreviewWage;
  @override
  State<EmployeeDirectoryPage> createState() => _EmployeeDirectoryPageState();
}

class _EmployeeDirectoryPageState extends State<EmployeeDirectoryPage> {
  final TextEditingController _search = TextEditingController();
  List<EmployeeProfile> _employees = <EmployeeProfile>[];
  bool _loading = true;
  bool _archived = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<EmployeeProfile> result = await widget.api.listEmployees(query: _search.text, archived: _archived);
      if (!mounted) return;
      setState(() => _employees = result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'The employee list could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Employee directory')),
        actions: [const LanguageMenuButton(), 
          if (widget.canWrite)
            IconButton(
              tooltip: tr(context, 'Add employee'),
              onPressed: () async {
                final saved = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => EmployeeFormPage(api: widget.api)),
                );
                if (saved == true) _load();
              },
              icon: const Icon(Icons.person_add_alt_1),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      labelText: tr(context, 'Search name or employee code'),
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(tooltip: tr(context, 'Search'), onPressed: _loading ? null : _load, icon: const Icon(Icons.search)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                FilterChip(
                  label: Text(tr(context, 'Show archived employees')),
                  selected: _archived,
                  onSelected: (value) {
                    setState(() => _archived = value);
                    _load();
                  },
                ),
                const Spacer(),
                Text('${_employees.length} ${tr(context, 'records')}', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Retry'))),
                            ],
                          ),
                        )
                      : _employees.isEmpty
                          ? Center(child: Text(tr(context, 'No employees match this search.')))
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.separated(
                                itemCount: _employees.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final EmployeeProfile employee = _employees[index];
                                  return ListTile(
                                    leading: CircleAvatar(child: Text(employee.fullName.isEmpty ? '?' : employee.fullName[0].toUpperCase())),
                                    title: Text(employee.fullName),
                                    subtitle: Text('${employee.employeeCode} · ${employee.designation} · ${employee.departmentName}'),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () {
                                      Navigator.of(context).push(MaterialPageRoute<void>(
                                        builder: (_) => EmployeeProfilePage(
                                          api: widget.api,
                                          employeeId: employee.id,
                                          canWrite: widget.canWrite,
                                          canManageQr: widget.canManageQr,
                                          canPreviewWage: widget.canPreviewWage,
                                        ),
                                      )).then((_) => _load());
                                    },
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmployeeProfilePage extends StatefulWidget {
  const EmployeeProfilePage({
    required this.api,
    this.employeeId,
    this.isOwnProfile = false,
    this.canWrite = false,
    this.canManageQr = false,
    this.canPreviewWage = false,
    super.key,
  });
  final ErpApiClient api;
  final String? employeeId;
  final bool isOwnProfile;
  final bool canWrite;
  final bool canManageQr;
  final bool canPreviewWage;
  @override
  State<EmployeeProfilePage> createState() => _EmployeeProfilePageState();
}

class _EmployeeProfilePageState extends State<EmployeeProfilePage> {
  EmployeeProfile? _employee;
  List<EmployeeDailyRate> _dailyRates = <EmployeeDailyRate>[];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final EmployeeProfile result = widget.isOwnProfile
          ? await widget.api.getMyEmployeeProfile()
          : await widget.api.getEmployeeProfile(widget.employeeId!);
      final List<EmployeeDailyRate> rates = widget.isOwnProfile
          ? <EmployeeDailyRate>[]
          : await widget.api.listEmployeeDailyRates(result.id);
      if (!mounted) return;
      setState(() {
        _employee = result;
        _dailyRates = rates;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'The employee profile could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final current = _employee;
    if (current == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EmployeeFormPage(api: widget.api, employee: current)),
    );
    if (saved == true) _load();
  }

  Future<void> _archiveOrRestore() async {
    final current = _employee;
    if (current == null) return;
    final archived = current.employmentStatus == 'ARCHIVED';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(archived ? tr(context, 'Restore employee?') : tr(context, 'Archive employee?')),
        content: Text(archived
          ? 'This restores the employee record. Login access and old QR codes remain disabled and must be managed separately.'
          : 'This archives the employee, disables the linked login and revokes active QR codes. Historical records are preserved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(archived ? tr(context, 'Restore') : tr(context, 'Archive'))),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (archived) {
        await widget.api.restoreEmployee(current.id);
      } else {
        await widget.api.archiveEmployee(current.id);
      }
      await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _employee;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isOwnProfile ? tr(context, 'My profile') : tr(context, 'Employee profile')),
        actions: [const LanguageMenuButton(), 
          if (current != null && widget.canPreviewWage)
            IconButton(
              tooltip: tr(context, 'Daily-wage preview'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => WagePreviewPage(api: widget.api, initialEmployee: current),
              )),
              icon: const Icon(Icons.payments_outlined),
            ),
          if (current != null && widget.canManageQr)
            IconButton(
              tooltip: tr(context, 'Employee QR'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => EmployeeQrPage(api: widget.api, employee: current),
              )),
              icon: const Icon(Icons.qr_code_2),
            ),
          if (current != null && widget.canWrite && current.employmentStatus != 'ARCHIVED')
            IconButton(tooltip: tr(context, 'Edit employee'), onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
          if (current != null && widget.canWrite)
            IconButton(
              tooltip: current.employmentStatus == 'ARCHIVED' ? tr(context, 'Restore employee') : tr(context, 'Archive employee'),
              onPressed: _archiveOrRestore,
              icon: Icon(current.employmentStatus == 'ARCHIVED' ? Icons.unarchive_outlined : Icons.archive_outlined),
            ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Retry'))),
                      ],
                    ),
                  ),
                )
              : current == null
                  ? Center(child: Text(tr(context, 'No employee profile found.')))
                  : _ProfileDetails(employee: current, dailyRates: _dailyRates),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.employee, required this.dailyRates});
  final EmployeeProfile employee;
  final List<EmployeeDailyRate> dailyRates;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: <Widget>[
                CircleAvatar(radius: 34, child: Text(employee.fullName.isEmpty ? '?' : employee.fullName[0].toUpperCase(), style: Theme.of(context).textTheme.headlineMedium)),
                const SizedBox(height: 12),
                Text(employee.fullName, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Text(employee.employeeCode),
                const SizedBox(height: 8),
                Chip(label: Text(employee.employmentStatus)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ProfileField(label: 'Designation', value: employee.designation),
        _ProfileField(label: 'Department', value: '${employee.departmentName} (${employee.departmentCode})'),
        _ProfileField(label: 'Joining date', value: _formatDate(employee.joiningDate)),
        _ProfileField(label: 'Phone', value: employee.phone ?? 'Not provided'),
        _ProfileField(label: 'Email', value: employee.email ?? 'Not provided'),
        _ProfileField(label: 'Address', value: employee.address ?? 'Not provided'),
        _ProfileField(
          label: 'Current daily wage',
          value: employee.currentDailyWage == null ? 'Not set' : '₹${employee.currentDailyWage!.toStringAsFixed(2)} per day',
        ),
        if (dailyRates.isNotEmpty) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(tr(context, 'Daily-wage history'), style: Theme.of(context).textTheme.titleMedium),
          ),
          ...dailyRates.map((rate) => _ProfileField(
            label: '₹${rate.dailyRate.toStringAsFixed(2)} per day',
            value: 'From ${_formatDate(rate.effectiveFrom)} · ${rate.effectiveTo == null ? 'Current rate' : 'Until ${_formatDate(rate.effectiveTo!)}'}',
          )),
        ],
      ],
    );
  }

  String _formatDate(DateTime value) => '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(label, style: Theme.of(context).textTheme.labelMedium),
      subtitle: SelectableText(value),
    ),
  );
}
