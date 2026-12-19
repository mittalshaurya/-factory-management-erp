import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';

class EmployeeDirectoryPage extends StatefulWidget {
  const EmployeeDirectoryPage({required this.api, super.key});
  final ErpApiClient api;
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
      appBar: AppBar(title: const Text('Employee directory')),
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
                    decoration: const InputDecoration(
                      labelText: 'Search name or employee code',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(tooltip: 'Search', onPressed: _loading ? null : _load, icon: const Icon(Icons.search)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                FilterChip(
                  label: const Text('Show archived employees'),
                  selected: _archived,
                  onSelected: (value) {
                    setState(() => _archived = value);
                    _load();
                  },
                ),
                const Spacer(),
                Text('\${_employees.length} records', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                            ],
                          ),
                        )
                      : _employees.isEmpty
                          ? const Center(child: Text('No employees match this search.'))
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
                                    subtitle: Text('\${employee.employeeCode} · \${employee.designation} · \${employee.departmentName}'),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () {
                                      Navigator.of(context).push(MaterialPageRoute<void>(
                                        builder: (_) => EmployeeProfilePage(api: widget.api, employeeId: employee.id),
                                      ));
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
  const EmployeeProfilePage({required this.api, this.employeeId, this.isOwnProfile = false, super.key});
  final ErpApiClient api;
  final String? employeeId;
  final bool isOwnProfile;
  @override
  State<EmployeeProfilePage> createState() => _EmployeeProfilePageState();
}

class _EmployeeProfilePageState extends State<EmployeeProfilePage> {
  EmployeeProfile? _employee;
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
      if (!mounted) return;
      setState(() => _employee = result);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isOwnProfile ? 'My profile' : 'Employee profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : _employee == null
                  ? const Center(child: Text('No employee profile found.'))
                  : _ProfileDetails(employee: _employee!),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.employee});
  final EmployeeProfile employee;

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
        _ProfileField(label: 'Department', value: '\${employee.departmentName} (\${employee.departmentCode})'),
        _ProfileField(label: 'Joining date', value: _formatDate(employee.joiningDate)),
        _ProfileField(label: 'Phone', value: employee.phone ?? 'Not provided'),
        _ProfileField(label: 'Email', value: employee.email ?? 'Not provided'),
        _ProfileField(label: 'Address', value: employee.address ?? 'Not provided'),
        _ProfileField(
          label: 'Current daily wage',
          value: employee.currentDailyWage == null ? 'Not set' : '₹\${employee.currentDailyWage!.toStringAsFixed(2)} per day',
        ),
      ],
    );
  }

  String _formatDate(DateTime value) => '\${value.day.toString().padLeft(2, '0')}/'
      '\${value.month.toString().padLeft(2, '0')}/\${value.year}';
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
