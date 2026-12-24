import 'package:flutter/material.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

/// One screen instance is opened for each approved Sales customer category.
class SalesCustomerSectionPage extends StatefulWidget {
  const SalesCustomerSectionPage({
    required this.api,
    required this.category,
    required this.canWrite,
    super.key,
  });

  final ErpApiClient api;
  final String category;
  final bool canWrite;

  @override
  State<SalesCustomerSectionPage> createState() => _SalesCustomerSectionPageState();
}

class _SalesCustomerSectionPageState extends State<SalesCustomerSectionPage> {
  final TextEditingController _search = TextEditingController();
  List<SalesCustomer> _customers = <SalesCustomer>[];
  bool _loading = true;
  String? _error;
  String _statusFilter = 'ACTIVE';

  bool? get _activeFilter => switch (_statusFilter) {
    'ACTIVE' => true,
    'INACTIVE' => false,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SalesCustomerSectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category || oldWidget.api != widget.api) {
      _load();
    }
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
      final values = await widget.api.listSalesCustomers(
        category: widget.category,
        active: _activeFilter,
        query: _search.text,
      );
      if (mounted) setState(() => _customers = values);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = tr(context, 'Customer directory could not be loaded.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showEditor({SalesCustomer? customer}) async {
    final name = TextEditingController(text: customer?.name ?? '');
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? dialogError;
    final bool editing = customer != null;

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(tr(dialogContext, editing ? 'Edit customer' : 'Add customer')),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextFormField(
                    controller: name,
                    autofocus: true,
                    maxLength: 150,
                    decoration: InputDecoration(
                      labelText: tr(dialogContext, 'Customer name'),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return tr(dialogContext, 'Enter the customer name.');
                      }
                      if (value.trim().length > 150) {
                        return tr(dialogContext, 'Customer name must be 150 characters or fewer.');
                      }
                      return null;
                    },
                  ),
                  if (dialogError != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(dialogError!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
                  ],
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: saving ? null : () => Navigator.of(dialogContext).pop(false),
              child: Text(tr(dialogContext, 'Cancel')),
            ),
            FilledButton(
              onPressed: saving ? null : () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() { saving = true; dialogError = null; });
                try {
                  if (customer == null) {
                    await widget.api.createSalesCustomer(
                      name: name.text,
                      category: widget.category,
                    );
                  } else {
                    await widget.api.updateSalesCustomer(
                      customerId: customer.id,
                      name: name.text,
                      category: widget.category,
                      version: customer.version,
                    );
                  }
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop(true);
                } on ApiException catch (error) {
                  if (dialogContext.mounted) setDialogState(() => dialogError = error.message);
                } catch (_) {
                  if (dialogContext.mounted) setDialogState(
                    () => dialogError = tr(dialogContext, 'Customer could not be saved.'),
                  );
                } finally {
                  if (dialogContext.mounted) setDialogState(() => saving = false);
                }
              },
              child: saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(tr(dialogContext, 'Save')),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    if (saved == true) await _load();
  }

  Future<void> _changeActive(SalesCustomer customer) async {
    final bool nextActive = !customer.active;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr(dialogContext, nextActive ? 'Activate customer?' : 'Deactivate customer?')),
        content: Text(tr(dialogContext, 'This changes the directory status only. Existing references remain intact.')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(tr(dialogContext, 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(tr(dialogContext, nextActive ? 'Activate' : 'Deactivate')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.setSalesCustomerActive(
        customerId: customer.id,
        active: nextActive,
        version: customer.version,
      );
      await _load();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = tr(context, 'Customer status could not be updated.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final String title = widget.category == 'PARAS' ? 'Paras customers' : 'Others customers';
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, title)),
        actions: <Widget>[const LanguageMenuButton()],
      ),
      floatingActionButton: widget.canWrite
          ? FloatingActionButton.extended(
              onPressed: () => _showEditor(),
              icon: const Icon(Icons.add),
              label: Text(tr(context, 'Add customer')),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Search customers'),
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _load(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: tr(context, 'Search'),
                    onPressed: _load,
                    icon: const Icon(Icons.search),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Refresh'),
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SegmentedButton<String>(
                segments: <ButtonSegment<String>>[
                  ButtonSegment<String>(value: 'ACTIVE', label: Text(tr(context, 'Active'))),
                  ButtonSegment<String>(value: 'INACTIVE', label: Text(tr(context, 'Inactive'))),
                  ButtonSegment<String>(value: 'ALL', label: Text(tr(context, 'All'))),
                ],
                selected: <String>{_statusFilter},
                onSelectionChanged: (selection) {
                  if (selection.isEmpty) return;
                  setState(() => _statusFilter = selection.first);
                  _load();
                },
              ),
            ),
            Expanded(child: _buildResults()),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(tr(context, 'Retry')),
              ),
            ],
          ),
        ),
      );
    }
    if (_customers.isEmpty) {
      return Center(child: Text(tr(context, 'No customers found.')));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
        itemCount: _customers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final customer = _customers[index];
          return Card(
            child: ListTile(
              title: Text(customer.name),
              subtitle: Text(tr(context, customer.active ? 'Active' : 'Inactive')),
              trailing: widget.canWrite
                  ? Wrap(
                      spacing: 0,
                      children: <Widget>[
                        IconButton(
                          tooltip: tr(context, 'Edit customer'),
                          onPressed: () => _showEditor(customer: customer),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: tr(context, customer.active ? 'Deactivate' : 'Activate'),
                          onPressed: () => _changeActive(customer),
                          icon: Icon(customer.active ? Icons.archive_outlined : Icons.unarchive_outlined),
                        ),
                      ],
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}
