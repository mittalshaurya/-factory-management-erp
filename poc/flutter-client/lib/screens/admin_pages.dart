import 'package:flutter/material.dart';

import '../app_localization.dart';
import '../api/erp_api_client.dart';
import '../api/erp_models.dart';

class EmployeeFormPage extends StatefulWidget {
  const EmployeeFormPage({required this.api, this.employee, super.key});
  final ErpApiClient api;
  final EmployeeProfile? employee;
  @override
  State<EmployeeFormPage> createState() => _EmployeeFormPageState();
}

class _EmployeeFormPageState extends State<EmployeeFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _designation = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _wage = TextEditingController();
  List<DepartmentOption> _departments = [];
  String? _department;
  DateTime _joiningDate = DateTime.now();
  DateTime _rateDate = DateTime.now();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  bool get _editing => widget.employee != null;

  @override
  void initState() {
    super.initState();
    final e = widget.employee;
    if (e != null) {
      _name.text = e.fullName;
      _designation.text = e.designation;
      _address.text = e.address ?? '';
      _phone.text = e.phone ?? '';
      _email.text = e.email ?? '';
      _department = e.departmentCode;
      _joiningDate = e.joiningDate;
    }
    _loadDepartments();
  }

  @override
  void dispose() {
    _name.dispose(); _designation.dispose(); _address.dispose();
    _phone.dispose(); _email.dispose(); _wage.dispose();
    super.dispose();
  }

  Future<void> _loadDepartments() async {
    try {
      final values = await widget.api.listDepartments();
      if (!mounted) return;
      setState(() {
        _departments = values;
        if (_department == null || !values.any((d) => d.code == _department)) {
          _department = values.isEmpty ? null : values.first.code;
        }
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Departments could not be loaded.'; _loading = false; });
    }
  }

  Future<DateTime?> _pickDate(DateTime current, {DateTime? first, DateTime? last}) {
    return showDatePicker(
      context: context,
      initialDate: current,
      firstDate: first ?? DateTime(1990),
      lastDate: last ?? DateTime(2100),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _department == null) return;
    final wage = _wage.text.trim().isEmpty ? null : double.tryParse(_wage.text.trim());
    if (_wage.text.trim().isNotEmpty && (wage == null || wage <= 0)) {
      setState(() => _error = 'Enter a valid daily wage greater than zero.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
            if (_editing) {
        await widget.api.updateEmployee(
          employeeId: widget.employee!.id,
          fullName: _name.text,
          designation: _designation.text,
          departmentCode: _department!,
          joiningDate: _joiningDate,
          address: _address.text,
          phone: _phone.text,
          email: _email.text,
          dailyWage: wage,
          dailyRateEffectiveFrom: wage == null ? null : _rateDate,
        );
      } else {
        await widget.api.createEmployee(
          fullName: _name.text,
          designation: _designation.text,
          departmentCode: _department!,
          joiningDate: _joiningDate,
          address: _address.text,
          phone: _phone.text,
          email: _email.text,
          dailyWage: wage,
          dailyRateEffectiveFrom: wage == null ? null : _rateDate,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The employee record could not be saved.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.employee;
    return Scaffold(
      appBar: AppBar(actions: <Widget>[const LanguageMenuButton()], title: Text(_editing ? tr(context, 'Edit employee') : tr(context, 'Add employee'))),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (e != null) ListTile(contentPadding: EdgeInsets.zero, title: Text(tr(context, 'Employee code')), subtitle: Text(e.employeeCode)),
                      TextFormField(controller: _name, decoration: InputDecoration(labelText: tr(context, 'Full name'), border: OutlineInputBorder()), validator: (v) => v == null || v.trim().isEmpty ? tr(context, 'Enter the employee name.') : null),
                      const SizedBox(height: 12),
                      TextFormField(controller: _designation, decoration: InputDecoration(labelText: tr(context, 'Designation'), border: OutlineInputBorder()), validator: (v) => v == null || v.trim().isEmpty ? tr(context, 'Enter the designation.') : null),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _department,
                        decoration: InputDecoration(labelText: tr(context, 'Department'), border: OutlineInputBorder()),
                        items: _departments.map((d) => DropdownMenuItem(value: d.code, child: Text(d.name))).toList(),
                        onChanged: (v) => setState(() => _department = v),
                        validator: (v) => v == null ? tr(context, 'Select a department.') : null,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final d = await _pickDate(_joiningDate, first: DateTime(1990), last: DateTime.now());
                          if (d != null) setState(() => _joiningDate = d);
                        },
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(tr(context, 'Joining date') + ': ' + _date(_joiningDate)),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr(context, 'Phone (optional)'), border: OutlineInputBorder())),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(labelText: tr(context, 'Email (optional)'), border: OutlineInputBorder()),
                        validator: (v) {
                          final s = v?.trim() ?? '';
                          return s.isNotEmpty && (!s.contains('@') || s.endsWith('@')) ? tr(context, 'Enter a valid email address.') : null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(controller: _address, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: tr(context, 'Address (optional)'), border: OutlineInputBorder())),
                      const SizedBox(height: 20),
                      Text(_editing ? tr(context, 'Daily wage update (optional)') : tr(context, 'Initial daily wage (optional)'), style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _wage,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: tr(context, 'Daily wage in ₹'), hintText: _editing ? 'Leave blank to keep current wage' : 'Leave blank if not set yet', border: const OutlineInputBorder()),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final first = widget.employee?.joiningDate ?? _joiningDate;
                          final d = await _pickDate(_rateDate.isBefore(first) ? first : _rateDate, first: first);
                          if (d != null) setState(() => _rateDate = d);
                        },
                        icon: const Icon(Icons.event_outlined),
                        label: Text(tr(context, 'Wage effective from') + ': ' + _date(_rateDate)),
                      ),
                      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _saving || _departments.isEmpty ? null : _save,
                        child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_editing ? tr(context, 'Save changes') : tr(context, 'Create employee')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  String _date(DateTime d) => d.day.toString().padLeft(2, '0') + '/' + d.month.toString().padLeft(2, '0') + '/' + d.year.toString();
}

class AccountAdministrationPage extends StatefulWidget {
  const AccountAdministrationPage({required this.api, super.key});
  final ErpApiClient api;
  @override
  State<AccountAdministrationPage> createState() => _AccountAdministrationPageState();
}

class _AccountAdministrationPageState extends State<AccountAdministrationPage> {
  List<AccountView> _accounts = [];
  List<EmployeeProfile> _employees = [];
  List<AccountRoleOption> _roles = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait<Object>([widget.api.listAccounts(), widget.api.listEmployees(), widget.api.listAssignableAccountRoles()]);
      if (!mounted) return;
      setState(() {
        _accounts = values[0] as List<AccountView>;
        _employees = (values[1] as List<EmployeeProfile>).where((e) => e.employmentStatus == 'ACTIVE').toList();
        _roles = values[2] as List<AccountRoleOption>;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Accounts could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final input = await showDialog<_AccountCreation>(context: context, builder: (_) => _CreateAccountDialog(employees: _employees));
    if (input == null) return;
    try {
      await widget.api.createEmployeeAccount(employeeId: input.employeeId, username: input.username, initialPassword: input.password);
      await _load();
    } on ApiException catch (e) { if (mounted) _message(e.message); }
  }

  Future<void> _toggle(AccountView account) async {
    final next = !account.enabled;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(next ? tr(context, 'Enable account?') : tr(context, 'Disable account?')),
        content: Text(next ? tr(context, 'The user will be able to sign in again.') : tr(context, 'The user will be signed out and will no longer be able to access the ERP.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(context, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(next ? tr(context, 'Enable') : tr(context, 'Disable'))),
        ],
      ),
    );
    if (yes != true) return;
    try { await widget.api.setAccountEnabled(account.id, next); await _load(); }
    on ApiException catch (e) { if (mounted) _message(e.message); }
  }

  Future<void> _changeRole(AccountView account) async {
    if (account.roleCode == 'ADMIN' || _roles.isEmpty) return;
    String selected = account.roleCode;
    final role = await showDialog<String>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, 'Change account role')),
        content: DropdownButtonFormField<String>(
          value: selected,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(dialogContext, 'Role')),
          items: _roles.map((item) => DropdownMenuItem<String>(
            value: item.code, child: Text(item.name))).toList(growable: false),
          onChanged: (value) { if (value != null) setDialogState(() => selected = value); },
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, selected),
            child: Text(tr(dialogContext, 'Save role'))),
        ],
      )),
    );
    if (role == null || role == account.roleCode) return;
    try {
      await widget.api.setAccountRole(accountId: account.id, roleCode: role);
      await _load();
      if (mounted) _message('Account role updated. The user must sign in again.');
    } on ApiException catch (e) { if (mounted) _message(e.message); }
  }

  Future<void> _reset(AccountView account) async {
    final password = await showDialog<String>(context: context, builder: (_) => const _ResetPasswordDialog());
    if (password == null) return;
    try {
      await widget.api.resetAccountPassword(accountId: account.id, newPassword: password);
      await _load();
      if (mounted) _message('Password reset. The user must change it at next sign-in.');
    } on ApiException catch (e) { if (mounted) _message(e.message); }
  }

  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'Account administration')),
      actions: [const LanguageMenuButton(), 
        IconButton(tooltip: tr(context, 'Refresh'), onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        IconButton(tooltip: tr(context, 'Create employee login'), onPressed: _loading ? null : _create, icon: const Icon(Icons.person_add_alt_1)),
      ],
    ),
    body: _loading
        ? Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
            : _accounts.isEmpty
                ? Center(child: Text(tr(context, 'No user accounts found.')))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _accounts.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final account = _accounts[index];
                      return ListTile(
                        leading: CircleAvatar(child: Icon(account.enabled ? Icons.person : Icons.person_off_outlined)),
                        title: Text(account.username),
                        subtitle: Text((account.employeeCode ?? tr(context, 'No employee')) + ' · ' + account.roleCode + ' · ' + (account.enabled ? tr(context, 'Enabled') : tr(context, 'Disabled'))),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) { if (v == 'toggle') _toggle(account); if (v == 'reset') _reset(account); if (v == 'role') _changeRole(account); },
                          itemBuilder: (_) => [
                            PopupMenuItem(value: 'toggle', child: Text(account.enabled ? tr(context, 'Disable account') : tr(context, 'Enable account'))),
                            PopupMenuItem(value: 'reset', child: Text(tr(context, 'Reset password'))),
                            if (account.roleCode != 'ADMIN') PopupMenuItem(value: 'role', child: Text(tr(context, 'Change account role'))),
                          ],
                        ),
                      );
                    },
                  ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _loading ? null : _create,
      icon: const Icon(Icons.person_add_alt_1),
      label: Text(tr(context, 'Create login')),
    ),
  );
}

class _AccountCreation {
  const _AccountCreation(this.employeeId, this.username, this.password);
  final String employeeId;
  final String username;
  final String password;
}

class _CreateAccountDialog extends StatefulWidget {
  const _CreateAccountDialog({required this.employees});
  final List<EmployeeProfile> employees;
  @override
  State<_CreateAccountDialog> createState() => _CreateAccountDialogState();
}

class _CreateAccountDialogState extends State<_CreateAccountDialog> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _employeeId;
  @override
  void initState() { super.initState(); if (widget.employees.isNotEmpty) _employeeId = widget.employees.first.id; }
  @override
  void dispose() { _username.dispose(); _password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'Create employee login')),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _employeeId,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr(context, 'Active employee')),
              items: widget.employees.map((e) => DropdownMenuItem(value: e.id, child: Text(e.employeeCode + ' · ' + e.fullName))).toList(),
              onChanged: (v) => setState(() => _employeeId = v),
              validator: (v) => v == null ? tr(context, 'Select an employee.') : null,
            ),
            TextFormField(controller: _username, decoration: InputDecoration(labelText: tr(context, 'Username')), validator: (v) => v == null || v.trim().isEmpty ? tr(context, 'Enter a username.') : null),
            TextFormField(controller: _password, obscureText: true, decoration: InputDecoration(labelText: tr(context, 'Initial password (14+ characters)')), validator: (v) => v == null || v.length < 14 ? tr(context, 'Use at least 14 characters.') : null),
            const SizedBox(height: 8),
            Text(tr(context, 'New employee accounts use the EMPLOYEE role and must change this password at first sign-in.')),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
      FilledButton(
        onPressed: widget.employees.isEmpty ? null : () {
          if (!_form.currentState!.validate() || _employeeId == null) return;
          Navigator.pop(context, _AccountCreation(_employeeId!, _username.text.trim(), _password.text));
        },
        child: Text(tr(context, 'Create account')),
      ),
    ],
  );
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog();
  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  @override
  void dispose() { _password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'Reset account password')),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _password,
        obscureText: true,
        autofocus: true,
        decoration: InputDecoration(labelText: tr(context, 'New temporary password')),
        validator: (v) => v == null || v.length < 14 ? tr(context, 'Use at least 14 characters.') : null,
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr(context, 'Cancel'))),
      FilledButton(onPressed: () { if (_form.currentState!.validate()) Navigator.pop(context, _password.text); }, child: Text(tr(context, 'Reset password'))),
    ],
  );
}
