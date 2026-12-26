import 'package:flutter/material.dart';

import '../app_localization.dart';

import '../api/erp_api_client.dart';
import '../api/erp_models.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({required this.api, super.key});
  final ErpApiClient api;
  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  AdminDashboardSummary? _summary;
  AdminDashboardActivityFeed? _activityFeed;
  Map<String, dynamic>? _operations;
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final value = await widget.api.getAdminDashboardSummary();
      final activity = await widget.api.getAdminDashboardActivity();
      final operations = await widget.api.getAdminDashboardOperations();
      if (mounted) {
        setState(() {
          _summary = value;
          _activityFeed = activity;
          _operations = operations;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'The Admin summary could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Factory management dashboard')),
        actions: <Widget>[const LanguageMenuButton(), 
          IconButton(tooltip: tr(context, 'Refresh summary'), onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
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
                      children: <Widget>[
                        Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: Text(tr(context, 'Retry'))),
                      ],
                    ),
                  ),
                )
              : summary == null
                  ? Center(child: Text(tr(context, 'No summary is available.')))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: <Widget>[
                          Text('${tr(context, 'As of')} ${_date(summary.asOfDate)}', style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: <Widget>[
                              _SummaryCard(title: tr(context, 'Active employees'), value: summary.activeEmployees.toString(), icon: Icons.groups_outlined),
                              _SummaryCard(title: tr(context, 'Archived employees'), value: summary.archivedEmployees.toString(), icon: Icons.archive_outlined),
                              _SummaryCard(title: tr(context, 'Enabled accounts'), value: summary.enabledAccounts.toString(), icon: Icons.verified_user_outlined),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(tr(context, "Today's attendance"), style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          ...AttendanceStatus.values.map((status) => Card(
                            child: ListTile(
                              leading: Icon(_statusIcon(status)),
                              title: Text(status.label),
                              trailing: Text(
                                (summary.attendanceToday[status] ?? 0).toString(),
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          )),
                          const SizedBox(height: 12),
                          Text(
                            'Attendance counts are for the factory business date. This summary is read from the secured API.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 24),
                          Text(tr(context, 'Factory operations overview'), style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Card(
                            child: ExpansionTile(
                              initiallyExpanded: true,
                              title: Text(tr(context, 'Sales and customer delivery')),
                              children: <Widget>[
                                _operationRows(context, _operations?['salesOrderStatuses']),
                                _operationRows(context, _operations?['salesDeliveryOutcomes']),
                                _operationRows(context, _operations?['salesDispatchRequestStatuses']),
                                ListTile(title: Text(tr(context, 'Overdue open Sales Orders')),
                                  trailing: Text((_operations?['overdueOpenSalesOrders'] ?? '—').toString())),
                              ],
                            ),
                          ),
                          _operationGroup(context, 'Purchasing', <String>['purchaseSummary']),
                          _operationGroup(context, 'Production and wastage', <String>[
                            'productionJobCardStatuses', 'productionBufferJobCards', 'productionWipByUnit', 'productionStageLast30Days',
                          ]),
                          _operationGroup(context, 'Dispatch and transport additions', <String>[
                            'dispatchShipmentStatuses', 'dispatchDeliveryStatuses', 'recentTransportAssignments',
                          ]),
                          _operationGroup(context, 'Warehouse stock and reservations', <String>[
                            'warehouseOnHandByItemType', 'warehouseActiveReservationsByItemType',
                          ]),
                          _operationGroup(context, 'Quality and Maintenance', <String>[
                            'qualityLatestFinishedBoxDispositions', 'maintenanceBreakdownStatuses',
                          ]),
                          Card(child: ListTile(
                            title: Text(tr(context, 'Audit events in the last 24 hours')),
                            trailing: Text((_operations?['recentAuditEvents24h'] ?? '—').toString()),
                          )),
                          _operationGroup(context, 'Financial information', <String>['financialSummary']),
                          const SizedBox(height: 24),
                          Text(tr(context, 'Recent activity'), style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          if ((_activityFeed?.items ?? const <AdminDashboardActivity>[]).isEmpty)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(tr(context, 'No recent activity.')),
                              ),
                            )
                          else
                            ..._activityFeed!.items.map((event) => Card(
                              child: ListTile(
                                leading: const Icon(Icons.history),
                                title: Text(event.action.replaceAll('_', ' ')),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text('${event.entityType} · ${_shortId(event.entityId)}'),
                                    if (event.actor != null) Text('${tr(context, 'By')}: ${event.actor}'),
                                    if (event.reason != null && event.reason!.trim().isNotEmpty)
                                      Text('${tr(context, 'Reason')}: ${event.reason}'),
                                  ],
                                ),
                                trailing: Text(
                                  _dateTime(event.occurredAt),
                                  textAlign: TextAlign.end,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            )),
                        ],
                      ),
                    ),
    );
  }

  Widget _operationGroup(BuildContext context, String title, List<String> keys) {
    final labels = <String, String>{
      'productionJobCardStatuses': 'Job Card status',
      'productionBufferJobCards': 'Job Cards designated as buffer stock',
      'productionWipByUnit': 'Available Corrugated WIP by unit',
      'salesDispatchRequestStatuses': 'Sales Dispatch Request status',
      'purchaseSummary': 'Purchasing and Goods Receipts',
      'productionStageLast30Days': 'Production output and wastage — last 30 days',
      'dispatchShipmentStatuses': 'Shipment status',
      'dispatchDeliveryStatuses': 'Transporter delivery status',
      'recentTransportAssignments': 'Recently used transporter, vehicle and driver records',
      'warehouseOnHandByItemType': 'Warehouse on-hand stock by item type',
      'warehouseActiveReservationsByItemType': 'Active stock reservations by item type',
      'qualityLatestFinishedBoxDispositions': 'Latest finished-box Quality disposition',
      'maintenanceBreakdownStatuses': 'Machine breakdown status',
      'financialSummary': 'Financial summary',
    };
    return Card(child: ExpansionTile(
      title: Text(tr(context, title)),
      children: keys.map((key) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(tr(context, labels[key] ?? key), style: Theme.of(context).textTheme.titleSmall)),
          _operationRows(context, _operations?[key]),
        ],
      )).toList(growable: false),
    ));
  }

  Widget _operationRows(BuildContext context, Object? value) {
    if (value == null) return Padding(
      padding: const EdgeInsets.all(12), child: Text(tr(context, 'No data available.')));
    if (value is List) {
      if (value.isEmpty) return Padding(
        padding: const EdgeInsets.all(12), child: Text(tr(context, 'No records.')));
      return Column(children: value.map((entry) {
        if (entry is! Map) return ListTile(title: Text(entry.toString()));
        final fields = Map<String, dynamic>.from(entry);
        final title = fields['display_name']?.toString()
          ?? fields['label']?.toString()
          ?? fields['record_type']?.toString()
          ?? tr(context, 'Record');
        final details = fields.entries.where((item) => item.key != 'display_name'
          && item.key != 'label' && item.value != null).map((item) =>
            '\${item.key.replaceAll('_', ' ')}: \${item.value}').join(' · ');
        return ListTile(dense: true, title: Text(title),
          subtitle: details.isEmpty ? null : Text(details),
          trailing: fields['value'] == null ? null : Text(fields['value'].toString()));
      }).toList(growable: false));
    }
    if (value is Map) {
      final fields = Map<String, dynamic>.from(value);
      return Column(children: fields.entries.map((entry) => ListTile(
        dense: true, title: Text(tr(context, entry.key.replaceAll('_', ' '))),
        subtitle: Text(entry.value.toString()),
      )).toList(growable: false));
    }
    return ListTile(dense: true, title: Text(value.toString()));
  }

  String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _dateTime(DateTime value) => '${_date(value.toLocal())} '
      '${value.toLocal().hour.toString().padLeft(2, '0')}:'
      '${value.toLocal().minute.toString().padLeft(2, '0')}';

  String _shortId(String value) => value.length <= 8 ? value : value.substring(0, 8);
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.value, required this.icon});
  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 26),
            const SizedBox(height: 12),
            Text(value, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    ),
  );
}

IconData _statusIcon(AttendanceStatus status) {
  switch (status) {
    case AttendanceStatus.present: return Icons.check_circle_outline;
    case AttendanceStatus.absent: return Icons.cancel_outlined;
    case AttendanceStatus.paidLeave: return Icons.event_available_outlined;
    case AttendanceStatus.halfDay: return Icons.timelapse_outlined;
  }
}
