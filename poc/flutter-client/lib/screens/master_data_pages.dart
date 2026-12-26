import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';
import '../app_localization.dart';

class MasterDataHomePage extends StatelessWidget {
  const MasterDataHomePage({
    required this.api,
    required this.canWrite,
    super.key,
  });

  final ErpApiClient api;
  final bool canWrite;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Master Data')),
        actions: <Widget>[const LanguageMenuButton()],
        bottom: TabBar(
          tabs: <Widget>[
            Tab(text: tr(context, 'Units')),
            Tab(text: tr(context, 'Items')),
            Tab(text: tr(context, 'Locations')),
            Tab(text: tr(context, 'Machines')),
          ],
        ),
      ),
      body: TabBarView(
        children: <Widget>[
          _UnitsTab(api: api, canWrite: canWrite),
          _ItemsTab(api: api, canWrite: canWrite),
          _LocationsTab(api: api, canWrite: canWrite),
          _MachinesTab(api: api, canWrite: canWrite),
        ],
      ),
    ),
  );
}

class _UnitsTab extends StatefulWidget {
  const _UnitsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_UnitsTab> createState() => _UnitsTabState();
}

class _UnitsTabState extends State<_UnitsTab> {
  List<UnitOfMeasure> _units = <UnitOfMeasure>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final units = await widget.api.listUnits();
      if (mounted) setState(() => _units = units);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([UnitOfMeasure? existing]) async {
    final formKey = GlobalKey<FormState>();
    final code = TextEditingController(text: existing?.code ?? '');
    final name = TextEditingController(text: existing?.name ?? '');
    final decimals = TextEditingController(text: (existing?.decimalPlaces ?? 2).toString());
    bool active = existing?.active ?? true;

    final saved = await showDialog<UnitOfMeasure>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(tr(context, existing == null ? 'Add unit' : 'Edit unit')),
            content: SizedBox(
              width: 420,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextFormField(
                      controller: code,
                      decoration: InputDecoration(labelText: tr(context, 'Unit code')),
                      validator: (value) => value == null || value.trim().isEmpty
                          ? tr(context, 'Enter a code.')
                          : null,
                    ),
                    TextFormField(
                      controller: name,
                      decoration: InputDecoration(labelText: tr(context, 'Unit name')),
                      validator: (value) => value == null || value.trim().isEmpty
                          ? tr(context, 'Enter a name.')
                          : null,
                    ),
                    TextFormField(
                      controller: decimals,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: tr(context, 'Decimal places (0–6)')),
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        return parsed == null || parsed < 0 || parsed > 6
                            ? tr(context, 'Enter a number from 0 to 6.')
                            : null;
                      },
                    ),
                    if (existing != null)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: active,
                        title: Text(tr(context, 'Active')),
                        onChanged: (value) => setDialogState(() => active = value ?? false),
                      ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Cancel'))),
              FilledButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  try {
                    final result = existing == null
                        ? await widget.api.createUnit(code: code.text, name: name.text, decimalPlaces: int.parse(decimals.text))
                        : await widget.api.updateUnit(id: existing.id, code: code.text, name: name.text,
                            decimalPlaces: int.parse(decimals.text), active: active);
                    if (dialogContext.mounted) Navigator.pop(dialogContext, result);
                  } catch (failure) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.toString())));
                  }
                },
                child: Text(tr(context, 'Save')),
              ),
            ],
          );
        },
      ),
    );
    code.dispose();
    name.dispose();
    decimals.dispose();
    if (saved != null) _load();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(tr(context, 'Units of measure'), style: Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip: tr(context, 'Refresh'), onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
            if (widget.canWrite)
              FilledButton.icon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: Text(tr(context, 'Add unit')),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _MasterError(message: _error!, onRetry: _load)
                  : _units.isEmpty
                      ? _MasterEmpty(message: tr(context, 'No units have been added yet.'))
                      : ListView.separated(
                          itemCount: _units.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final unit = _units[index];
                            return ListTile(
                              title: Text('${unit.name}  ·  ${unit.code}'),
                              subtitle: Text('${tr(context, 'Decimal places')}: ${unit.decimalPlaces}'),
                              leading: Icon(unit.active ? Icons.straighten : Icons.pause_circle_outline),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(tr(context, unit.active ? 'Active' : 'Inactive')),
                                  if (widget.canWrite)
                                    IconButton(tooltip: tr(context, 'Edit'), onPressed: () => _edit(unit), icon: const Icon(Icons.edit_outlined)),
                                ],
                              ),
                            );
                          },
                        ),
        ),
      ],
    ),
  );
}

class _ItemsTab extends StatefulWidget {
  const _ItemsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_ItemsTab> createState() => _ItemsTabState();
}

class _ItemsTabState extends State<_ItemsTab> {
  List<ItemMaster> _items = <ItemMaster>[];
  List<UnitOfMeasure> _units = <UnitOfMeasure>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        widget.api.listItems(),
        widget.api.listUnits(),
      ]);
      if (mounted) {
        setState(() {
          _items = results[0] as List<ItemMaster>;
          _units = results[1] as List<UnitOfMeasure>;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([ItemMaster? existing]) async {
    final activeUnits = _units.where((unit) => unit.active).toList(growable: false);
    if (activeUnits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context, 'Add an active unit before creating an item.'))));
      return;
    }
    final formKey = GlobalKey<FormState>();
    final code = TextEditingController(text: existing?.code ?? '');
    final name = TextEditingController(text: existing?.name ?? '');
    final category = TextEditingController(text: existing?.category ?? '');
    final specification = TextEditingController(text: existing?.specificationNotes ?? '');
    String? baseUnitId = existing?.baseUnitId ?? activeUnits.first.id;
    String? itemType = existing?.itemType;
    bool active = existing?.active ?? true;

    final saved = await showDialog<ItemMaster>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, existing == null ? 'Add item' : 'Edit item')),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextFormField(
                      controller: code,
                      decoration: InputDecoration(labelText: tr(context, 'Item code')),
                      validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a code.') : null,
                    ),
                    TextFormField(
                      controller: name,
                      decoration: InputDecoration(labelText: tr(context, 'Item name')),
                      validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a name.') : null,
                    ),
                    TextFormField(controller: category, decoration: InputDecoration(labelText: tr(context, 'Category (optional)'))),
                    DropdownButtonFormField<String>(
                      value: itemType,
                      decoration: InputDecoration(labelText: tr(context, 'Item type')),
                      items: <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'RAW_MATERIAL', child: Text(tr(context, 'Raw Material'))),
                        DropdownMenuItem(value: 'FINISHED_GOOD', child: Text(tr(context, 'Finished Good'))),
                        DropdownMenuItem(value: 'SPARE_PART', child: Text(tr(context, 'Spare Part'))),
                      ],
                      onChanged: (value) => setDialogState(() => itemType = value),
                      validator: (value) => value == null ? tr(context, 'Select an item type.') : null,
                    ),
                    DropdownButtonFormField<String>(
                      value: baseUnitId,
                      decoration: InputDecoration(labelText: tr(context, 'Base unit')),
                      items: activeUnits.map((unit) => DropdownMenuItem<String>(
                        value: unit.id, child: Text('${unit.name} · ${unit.code}'),
                      )).toList(growable: false),
                      onChanged: (value) => setDialogState(() => baseUnitId = value),
                      validator: (value) => value == null ? tr(context, 'Select a base unit.') : null,
                    ),
                    TextFormField(
                      controller: specification,
                      maxLines: 3,
                      decoration: InputDecoration(labelText: tr(context, 'Specification notes (optional)')),
                    ),
                    if (existing != null)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: active,
                        title: Text(tr(context, 'Active')),
                        onChanged: (value) => setDialogState(() => active = value ?? false),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Cancel'))),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate() || baseUnitId == null || itemType == null) return;
                try {
                  final result = existing == null
                      ? await widget.api.createItem(code: code.text, name: name.text, baseUnitId: baseUnitId!, itemType: itemType!,
                          category: category.text, specificationNotes: specification.text)
                      : await widget.api.updateItem(id: existing.id, code: code.text, name: name.text,
                          baseUnitId: baseUnitId!, itemType: itemType!, active: active, category: category.text,
                          specificationNotes: specification.text);
                  if (dialogContext.mounted) Navigator.pop(dialogContext, result);
                } catch (failure) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.toString())));
                }
              },
              child: Text(tr(context, 'Save')),
            ),
          ],
        ),
      ),
    );
    code.dispose();
    name.dispose();
    category.dispose();
    specification.dispose();
    if (saved != null) _load();
  }

  Future<void> _showConversions(ItemMaster item) async {
    List<ItemUnitConversion>? conversions;
    String? error;
    try {
      conversions = await widget.api.listItemConversions(item.id);
    } catch (failure) {
      error = failure.toString();
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final conversionRows = conversions ?? <ItemUnitConversion>[];
          final loadError = error;
          return AlertDialog(
          title: Text('${tr(context, 'Unit conversions')}: ${item.code}'),
          content: SizedBox(
            width: 440,
            child: loadError != null
                ? Text(loadError)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (conversionRows.isEmpty) Text(tr(context, 'No conversions have been defined.')),
                      ...conversionRows.map((conversion) => ListTile(
                        dense: true,
                        title: Text('${conversion.unitName} · ${conversion.unitCode}'),
                        subtitle: Text(conversion.baseUnit
                            ? tr(context, 'Base unit · factor 1')
                            : '${tr(context, 'Factor to base unit')}: ${conversion.factorToBase}'),
                      )),
                    ],
                  ),
          ),
          actions: <Widget>[
            if (widget.canWrite && item.active)
              TextButton.icon(
                onPressed: () async {
                  await _addConversion(item, conversionRows);
                  try {
                    conversions = await widget.api.listItemConversions(item.id);
                    error = null;
                  } catch (failure) { error = failure.toString(); }
                  setDialogState(() {});
                },
                icon: const Icon(Icons.add),
                label: Text(tr(context, 'Add conversion')),
              ),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Close'))),
          ],
        );
        },
      ),
    );
  }

  Future<void> _addConversion(ItemMaster item, List<ItemUnitConversion> existing) async {
    final used = existing.map((conversion) => conversion.unitId).toSet();
    final available = _units.where((unit) => unit.active && unit.id != item.baseUnitId && !used.contains(unit.id)).toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context, 'No unused active units are available.'))));
      return;
    }
    final formKey = GlobalKey<FormState>();
    final factor = TextEditingController(text: '1');
    String? unitId = available.first.id;
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Add item conversion')),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  value: unitId,
                  decoration: InputDecoration(labelText: tr(context, 'Alternate unit')),
                  items: available.map((unit) => DropdownMenuItem<String>(
                    value: unit.id, child: Text('${unit.name} · ${unit.code}'),
                  )).toList(growable: false),
                  onChanged: (value) => setDialogState(() => unitId = value),
                ),
                TextFormField(
                  controller: factor,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: tr(context, 'Factor to base unit')),
                  validator: (value) {
                    final parsed = double.tryParse(value ?? '');
                    return parsed == null || parsed <= 0 || (value?.contains('.') == true && value!.split('.').last.length > 6)
                        ? tr(context, 'Enter a positive factor with up to 6 decimals.')
                        : null;
                  },
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr(context, 'Cancel'))),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate() || unitId == null) return;
                try {
                  await widget.api.addItemConversion(itemId: item.id, unitId: unitId!, factorToBase: double.parse(factor.text));
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (failure) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.toString())));
                }
              },
              child: Text(tr(context, 'Save')),
            ),
          ],
        ),
      ),
    );
    factor.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(tr(context, 'Item master'), style: Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip: tr(context, 'Refresh'), onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
            if (widget.canWrite)
              FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add), label: Text(tr(context, 'Add item'))),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _MasterError(message: _error!, onRetry: _load)
                  : _items.isEmpty
                      ? _MasterEmpty(message: tr(context, 'No items have been added yet.'))
                      : ListView.separated(
                          itemCount: _items.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return ListTile(
                              title: Text('${item.name} · ${item.code}'),
                              subtitle: Text('${tr(context, 'Item type')}: ${item.itemType == null ? tr(context, 'Unclassified') : tr(context, item.itemType == 'RAW_MATERIAL' ? 'Raw Material' : item.itemType == 'FINISHED_GOOD' ? 'Finished Good' : 'Spare Part')}'
                                  ' · ${tr(context, 'Base unit')}: ${item.baseUnitCode}'
                                  '${item.category == null ? '' : ' · ${item.category}'}'),
                              leading: Icon(item.active ? Icons.inventory_2_outlined : Icons.pause_circle_outline),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') _edit(item);
                                  if (value == 'conversions') _showConversions(item);
                                },
                                itemBuilder: (_) => <PopupMenuEntry<String>>[
                                  PopupMenuItem(value: 'conversions', child: Text(tr(context, 'Unit conversions'))),
                                  if (widget.canWrite) PopupMenuItem(value: 'edit', child: Text(tr(context, 'Edit'))),
                                ],
                              ),
                            );
                          },
                        ),
        ),
      ],
    ),
  );
}

class _LocationsTab extends StatefulWidget {
  const _LocationsTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_LocationsTab> createState() => _LocationsTabState();
}

class _LocationsTabState extends State<_LocationsTab> {
  List<StorageLocation> _locations = <StorageLocation>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.api.listLocations();
      if (mounted) setState(() => _locations = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([StorageLocation? existing]) async {
    final activeParents = _locations.where((location) => location.active && location.id != existing?.id).toList();
    final formKey = GlobalKey<FormState>();
    final code = TextEditingController(text: existing?.code ?? '');
    final name = TextEditingController(text: existing?.name ?? '');
    final type = TextEditingController(text: existing?.locationType ?? '');
    final description = TextEditingController(text: existing?.description ?? '');
    String? parentId = existing?.parentId;
    bool active = existing?.active ?? true;

    final saved = await showDialog<StorageLocation>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, existing == null ? 'Add location' : 'Edit location')),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextFormField(controller: code, decoration: InputDecoration(labelText: tr(context, 'Location code')),
                      validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a code.') : null),
                    TextFormField(controller: name, decoration: InputDecoration(labelText: tr(context, 'Location name')),
                      validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a name.') : null),
                    TextFormField(controller: type, decoration: InputDecoration(labelText: tr(context, 'Location type')),
                      validator: (value) => value == null || value.trim().isEmpty ? tr(context, 'Enter a location type.') : null),
                    DropdownButtonFormField<String?>(
                      value: parentId,
                      decoration: InputDecoration(labelText: tr(context, 'Parent location (optional)')),
                      items: <DropdownMenuItem<String?>>[
                        DropdownMenuItem<String?>(value: null, child: Text(tr(context, 'No parent'))),
                        ...activeParents.map((location) => DropdownMenuItem<String?>(
                          value: location.id, child: Text('${location.name} · ${location.code}'),
                        )),
                      ],
                      onChanged: (value) => setDialogState(() => parentId = value),
                    ),
                    TextFormField(controller: description, maxLines: 3,
                      decoration: InputDecoration(labelText: tr(context, 'Description (optional)'))),
                    if (existing != null)
                      CheckboxListTile(contentPadding: EdgeInsets.zero, value: active,
                        title: Text(tr(context, 'Active')),
                        onChanged: (value) => setDialogState(() => active = value ?? false)),
                  ],
                ),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(tr(context, 'Cancel'))),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  final result = existing == null
                      ? await widget.api.createLocation(code: code.text, name: name.text,
                          locationType: type.text, parentId: parentId, description: description.text)
                      : await widget.api.updateLocation(id: existing.id, code: code.text, name: name.text,
                          locationType: type.text, parentId: parentId, active: active, description: description.text);
                  if (dialogContext.mounted) Navigator.pop(dialogContext, result);
                } catch (failure) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.toString())));
                }
              },
              child: Text(tr(context, 'Save')),
            ),
          ],
        ),
      ),
    );
    code.dispose();
    name.dispose();
    type.dispose();
    description.dispose();
    if (saved != null) _load();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(tr(context, 'Storage locations'), style: Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip: tr(context, 'Refresh'), onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
            if (widget.canWrite)
              FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add), label: Text(tr(context, 'Add location'))),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _MasterError(message: _error!, onRetry: _load)
                  : _locations.isEmpty
                      ? _MasterEmpty(message: tr(context, 'No storage locations have been added yet.'))
                      : ListView.separated(
                          itemCount: _locations.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final location = _locations[index];
                            return ListTile(
                              title: Text('${location.name} · ${location.code}'),
                              subtitle: Text('${location.locationType}'
                                  '${location.parentCode == null ? '' : ' · ${tr(context, 'Parent')}: ${location.parentCode}'}'),
                              leading: Icon(location.active ? Icons.warehouse_outlined : Icons.pause_circle_outline),
                              trailing: widget.canWrite
                                  ? IconButton(tooltip: tr(context, 'Edit'), onPressed: () => _edit(location), icon: const Icon(Icons.edit_outlined))
                                  : Text(tr(context, location.active ? 'Active' : 'Inactive')),
                            );
                          },
                        ),
        ),
      ],
    ),
  );
}

class _MachinesTab extends StatefulWidget {
  const _MachinesTab({required this.api, required this.canWrite});
  final ErpApiClient api;
  final bool canWrite;

  @override
  State<_MachinesTab> createState() => _MachinesTabState();
}

class _MachinesTabState extends State<_MachinesTab> {
  List<MachineView> _machines = <MachineView>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await widget.api.listMachines();
      if (mounted) setState(() => _machines = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([MachineView? existing]) async {
    final formKey = GlobalKey<FormState>();
    final code = TextEditingController(text: existing?.machineCode ?? '');
    final name = TextEditingController(text: existing?.name ?? '');
    final type = TextEditingController(text: existing?.machineType ?? 'PRODUCTION');
    final manufacturer = TextEditingController(text: existing?.manufacturer ?? '');
    final model = TextEditingController(text: existing?.modelNumber ?? '');
    final serial = TextEditingController(text: existing?.serialNumber ?? '');
    final specifications = TextEditingController(text: existing?.specificationNotes ?? '');
    final installation = TextEditingController(
      text: existing?.installationDate == null ? '' : _dateText(existing!.installationDate!));
    final location = TextEditingController(text: existing?.locationDescription ?? '');
    bool active = existing?.active ?? true;

    final saved = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(tr(dialogContext, existing == null ? 'Register machine' : 'Edit machine master')),
        content: SizedBox(width: 520, child: Form(key: formKey, child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            TextFormField(controller: code, enabled: existing == null,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Machine code')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Enter a machine code.') : null),
            TextFormField(controller: name,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Machine name')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Required') : null),
            TextFormField(controller: type,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Machine type')),
              validator: (value) => value == null || value.trim().isEmpty
                ? tr(dialogContext, 'Required') : null),
            TextFormField(controller: manufacturer, decoration: InputDecoration(labelText: tr(dialogContext, 'Manufacturer'))),
            TextFormField(controller: model, decoration: InputDecoration(labelText: tr(dialogContext, 'Model number'))),
            TextFormField(controller: serial, decoration: InputDecoration(labelText: tr(dialogContext, 'Serial number'))),
            TextFormField(controller: specifications, minLines: 2, maxLines: 4,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Specifications'))),
            TextFormField(controller: installation,
              decoration: InputDecoration(labelText: tr(dialogContext, 'Installation date (YYYY-MM-DD)')),
              validator: (value) => value == null || value.trim().isEmpty || DateTime.tryParse(value.trim()) != null
                ? null : tr(dialogContext, 'Use YYYY-MM-DD for the installation date.')),
            TextFormField(controller: location, decoration: InputDecoration(labelText: tr(dialogContext, 'Machine location'))),
            if (existing != null) SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(dialogContext, 'Active')),
              value: active,
              onChanged: (value) => setDialogState(() => active = value),
            ),
            if (existing != null) Text(tr(dialogContext, 'Machine code and permanent QR cannot be changed.')),
          ]),
        ))),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel'))),
          FilledButton(onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              final date = installation.text.trim().isEmpty ? null : DateTime.parse(installation.text.trim());
              if (existing == null) {
                await widget.api.createMachine(machineCode: code.text, name: name.text,
                  machineType: type.text, manufacturer: manufacturer.text, modelNumber: model.text,
                  serialNumber: serial.text, specificationNotes: specifications.text,
                  installationDate: date, locationDescription: location.text);
              } else {
                await widget.api.updateMachine(id: existing.id, name: name.text, machineType: type.text,
                  active: active, manufacturer: manufacturer.text, modelNumber: model.text,
                  serialNumber: serial.text, specificationNotes: specifications.text,
                  installationDate: date, locationDescription: location.text);
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(error.toString())));
            }
          }, child: Text(tr(dialogContext, existing == null ? 'Register' : 'Save changes'))),
        ],
      )));
    code.dispose(); name.dispose(); type.dispose(); manufacturer.dispose(); model.dispose();
    serial.dispose(); specifications.dispose(); installation.dispose(); location.dispose();
    if (saved == true && mounted) await _load();
  }

  Future<void> _printQr(MachineView machine) async {
    final document = pw.Document();
    document.addPage(pw.Page(
      pageFormat: PdfPageFormat.a6,
      build: (context) => pw.Center(child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: <pw.Widget>[
          pw.Text(machine.name, style: pw.TextStyle(fontSize: 16)),
          pw.SizedBox(height: 8),
          pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: machine.qrPayload, width: 150, height: 150),
          pw.SizedBox(height: 8),
          pw.Text(machine.machineCode, style: pw.TextStyle(fontSize: 13)),
        ],
      )),
    ));
    await Printing.layoutPdf(
      name: 'machine-${machine.machineCode}-qr.pdf',
      onLayout: (_) async => document.save(),
    );
  }

  String _dateText(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Column(children: <Widget>[
    if (widget.canWrite) Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Align(alignment: Alignment.centerRight,
        child: FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add),
          label: Text(tr(context, 'Register machine')))),
    ),
    Expanded(child: _loading ? const Center(child: CircularProgressIndicator())
      : _error != null ? _MasterError(message: _error!, onRetry: _load)
      : RefreshIndicator(onRefresh: _load, child: _machines.isEmpty
        ? _MasterEmpty(message: tr(context, 'No machines have been registered yet.'))
        : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _machines.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final machine = _machines[index];
              return Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(color: Colors.white, padding: const EdgeInsets.all(6),
                    child: QrImageView(data: machine.qrPayload, size: 104)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                    Text(machine.name, style: Theme.of(context).textTheme.titleMedium),
                    Text('${machine.machineCode} · ${machine.machineType}'),
                    if (machine.manufacturer != null || machine.modelNumber != null)
                      Text('${machine.manufacturer ?? ''} ${machine.modelNumber ?? ''}'.trim()),
                    if (machine.serialNumber != null) Text('${tr(context, 'Serial number')}: ${machine.serialNumber}'),
                    Text(tr(context, machine.active ? 'Active' : 'Inactive')),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: <Widget>[
                      OutlinedButton.icon(onPressed: () => _printQr(machine),
                        icon: const Icon(Icons.print_outlined), label: Text(tr(context, 'Print QR'))),
                      if (widget.canWrite) OutlinedButton.icon(onPressed: () => _edit(machine),
                        icon: const Icon(Icons.edit_outlined), label: Text(tr(context, 'Edit'))),
                    ]),
                  ])),
                ],
              )));
            },
          ))),
  ]);
}

class _MasterEmpty extends StatelessWidget {
  const _MasterEmpty({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

class _MasterError extends StatelessWidget {
  const _MasterError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Retry'))),
        ],
      ),
    ),
  );
}
