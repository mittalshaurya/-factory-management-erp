import 'package:flutter/material.dart';

import '../app_localization.dart';
import '../api/erp_models.dart';
import '../auth/auth_controller.dart';
import 'employee_pages.dart';
import 'admin_pages.dart';
import 'attendance_pages.dart';
import 'admin_dashboard_page.dart';
import 'scanner_tools_page.dart';
import 'master_data_pages.dart';
import 'warehouse_pages.dart';
import 'quality_management_pages.dart';
import 'purchases_pages.dart';
import 'sales_customer_pages.dart';
import 'admin_audit_explorer_page.dart';
import 'home_module_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({required this.auth, super.key});
  final AuthController auth;

  static const Color _sales = Color(0xFF557C8A);
  static const Color _purchases = Color(0xFF638276);
  static const Color _quality = Color(0xFF827394);
  static const Color _people = Color(0xFF5C7898);
  static const Color _attendance = Color(0xFF71866B);
  static const Color _wages = Color(0xFF9A8057);
  static const Color _admin = Color(0xFF687B87);
  static const Color _masterData = Color(0xFF81815D);
  static const Color _warehouse = Color(0xFF9A715F);
  static const Color _audit = Color(0xFF77758D);
  static const Color _tools = Color(0xFF68858B);

  @override
  Widget build(BuildContext context) {
    final AccountSummary account = auth.account!;
    final bool canReadEmployees = account.hasPermission('employee:read');
    final bool canWriteEmployees = account.hasPermission('employee:write');
    final bool canManageAccounts = account.hasPermission('accounts:manage');
    final bool canReadMasterData = account.hasPermission('master:read');
    final bool canWriteMasterData = account.hasPermission('master:write');
    final bool canReadWarehouse = account.hasPermission('warehouse:read');
    final bool canWriteWarehouse = account.hasPermission('warehouse:write');
    final bool canReadQuality = account.hasPermission('quality:read') ||
        account.hasPermission('quality:report') ||
        account.hasPermission('quality:special-attention:review');
    final bool canReadPurchases = account.hasPermission('purchases:read');
    final bool canWritePurchases = account.hasPermission('purchases:write');
    final bool canReadSales = account.hasPermission('sales:read');
    final bool canWriteSales = account.hasPermission('sales:write');
    final bool canReadAudit = account.hasPermission('audit:read');
    final bool canManageQr = account.hasPermission('qr:manage');
    final bool canReadAttendance = account.hasPermission('attendance:read');
    final bool canWriteAttendance =
        account.hasPermission('attendance:write') && canReadEmployees;
    final bool canPreviewWages =
        account.hasPermission('wage:preview') && canReadEmployees;

    final entries = <_ModuleEntry>[
      if (canReadSales)
        _ModuleEntry(
          group: 'Operations',
          icon: Icons.storefront_outlined,
          title: tr(context, 'Paras customers'),
          subtitle: tr(context, 'Manage Paras customer records.'),
          color: _sales,
          onTap: () => _open(context, SalesCustomerSectionPage(
            api: auth.api,
            category: 'PARAS',
            canWrite: canWriteSales,
          )),
        ),
      if (canReadSales)
        _ModuleEntry(
          group: 'Operations',
          icon: Icons.business_outlined,
          title: tr(context, 'Others customers'),
          subtitle: tr(context, 'Manage Others customer records.'),
          color: _sales,
          onTap: () => _open(context, SalesCustomerSectionPage(
            api: auth.api,
            category: 'OTHERS',
            canWrite: canWriteSales,
          )),
        ),
      if (canReadPurchases)
        _ModuleEntry(
          group: 'Operations',
          icon: Icons.shopping_cart_outlined,
          title: tr(context, 'Purchases Management'),
          subtitle: tr(context, 'Manage suppliers, purchase orders and goods receipts.'),
          color: _purchases,
          onTap: () => _open(context, PurchasesHomePage(
            api: auth.api,
            canWrite: canWritePurchases,
          )),
        ),
      if (canReadQuality)
        _ModuleEntry(
          group: 'Operations',
          icon: Icons.fact_check_outlined,
          title: tr(context, 'Quality Management'),
          subtitle: tr(context, 'Inspect production, incoming materials and finished products.'),
          color: _quality,
          onTap: () => _open(context, QualityManagementPage(
            api: auth.api,
            permissions: account.permissions.toSet(),
          )),
        ),
      if (canReadWarehouse)
        _ModuleEntry(
          group: 'Operations',
          icon: Icons.warehouse_outlined,
          title: tr(context, 'Warehouse Management'),
          subtitle: tr(context, 'View stock, transfers, physical inward checks and stocktakes.'),
          color: _warehouse,
          onTap: () => _open(context, WarehouseHomePage(
            api: auth.api,
            canWrite: canWriteWarehouse,
          )),
        ),
      if (canReadEmployees)
        _ModuleEntry(
          group: 'People & attendance',
          icon: Icons.groups_outlined,
          title: tr(context, 'Employee directory'),
          subtitle: tr(context, 'Search and view active or archived employee records.'),
          color: _people,
          onTap: () => _open(context, EmployeeDirectoryPage(
            api: auth.api,
            canWrite: canWriteEmployees,
            canManageQr: canManageQr,
            canPreviewWage: canPreviewWages,
          )),
        ),
      if (account.employeeId != null)
        _ModuleEntry(
          group: 'People & attendance',
          icon: Icons.badge_outlined,
          title: tr(context, 'My employee profile'),
          subtitle: tr(context, 'View the employee record linked to this login.'),
          color: _people,
          onTap: () => _open(context, EmployeeProfilePage(
            api: auth.api,
            isOwnProfile: true,
            canPreviewWage: canPreviewWages,
          )),
        ),
      if (account.employeeId != null)
        _ModuleEntry(
          group: 'People & attendance',
          icon: Icons.event_note_outlined,
          title: tr(context, 'My attendance'),
          subtitle: tr(context, 'View your monthly attendance history.'),
          color: _attendance,
          onTap: () => _open(context, MyAttendancePage(api: auth.api)),
        ),
      if (canReadAttendance)
        _ModuleEntry(
          group: 'People & attendance',
          icon: Icons.fact_check_outlined,
          title: tr(context, 'Attendance register'),
          subtitle: canWriteAttendance
              ? tr(context, 'Record attendance and correct existing entries.')
              : tr(context, 'View attendance records by month.'),
          color: _attendance,
          onTap: () => _open(context, AttendanceRegisterPage(
            api: auth.api,
            canWrite: canWriteAttendance,
          )),
        ),
      if (canPreviewWages)
        _ModuleEntry(
          group: 'People & attendance',
          icon: Icons.payments_outlined,
          title: tr(context, 'Daily-wage preview'),
          subtitle: tr(context, 'Preview monthly attendance-based wages; no payments are processed.'),
          color: _wages,
          onTap: () => _open(context, WagePreviewPage(api: auth.api)),
        ),
      if (canReadEmployees)
        _ModuleEntry(
          group: 'People & attendance',
          icon: Icons.dashboard_outlined,
          title: tr(context, 'Admin summary'),
          subtitle: tr(context, 'Employee, account and today’s attendance totals.'),
          color: _admin,
          onTap: () => _open(context, AdminDashboardPage(api: auth.api)),
        ),
      if (canManageAccounts)
        _ModuleEntry(
          group: 'Administration & tools',
          icon: Icons.manage_accounts_outlined,
          title: tr(context, 'Account administration'),
          subtitle: tr(context, 'Create employee logins, disable or enable access, and reset passwords.'),
          color: _admin,
          onTap: () => _open(context, AccountAdministrationPage(api: auth.api)),
        ),
      if (canReadAudit)
        _ModuleEntry(
          group: 'Administration & tools',
          icon: Icons.manage_search,
          title: tr(context, 'Audit explorer'),
          subtitle: tr(context, 'Search the system activity history and review who changed records.'),
          color: _audit,
          onTap: () => _open(context, AdminAuditExplorerPage(api: auth.api)),
        ),
      if (canReadMasterData)
        _ModuleEntry(
          group: 'Administration & tools',
          icon: Icons.inventory_2_outlined,
          title: tr(context, 'Master Data'),
          subtitle: tr(context, 'Manage units, item specifications and storage locations.'),
          color: _masterData,
          onTap: () => _open(context, MasterDataHomePage(
            api: auth.api,
            canWrite: canWriteMasterData,
          )),
        ),
      if (canReadEmployees)
        _ModuleEntry(
          group: 'Administration & tools',
          icon: Icons.qr_code_scanner,
          title: tr(context, 'QR scanner and print tools'),
          subtitle: tr(context, 'Resolve employee QR codes and open the print tools.'),
          color: _tools,
          onTap: () => _open(context, ScannerToolsPage(api: auth.api)),
        ),
    ];

    final groupedEntries = <String, List<_ModuleEntry>>{};
    for (final entry in entries) {
      groupedEntries.putIfAbsent(entry.group, () => <_ModuleEntry>[]).add(entry);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Factory ERP')),
        actions: <Widget>[
          const LanguageMenuButton(),
          IconButton(
            tooltip: tr(context, 'Sign out'),
            onPressed: auth.busy ? null : auth.signOut,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 980) {
            return _dashboard(context, account, groupedEntries, entries,
                showSidebar: false);
          }
          return Row(
            children: <Widget>[
              SizedBox(
                width: 238,
                child: _sidebar(context, account, groupedEntries, entries),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              Expanded(
                child: _dashboard(context, account, groupedEntries, entries,
                    showSidebar: true),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sidebar(
    BuildContext context,
    AccountSummary account,
    Map<String, List<_ModuleEntry>> groupedEntries,
    List<_ModuleEntry> entries,
  ) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 16, 18),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(Icons.widgets_outlined,
                      color: colors.onPrimary, size: 21),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Factory ERP',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 10),
            child: Text(
              tr(context, 'WORKSPACE'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: <Widget>[
                for (final group in groupedEntries.entries) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 14, 8, 6),
                    child: Text(
                      tr(context, group.key),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  for (final entry in group.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        leading: Icon(entry.icon, color: entry.color, size: 20),
                        title: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        onTap: entry.onTap,
                      ),
                    ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: colors.secondaryContainer,
                      child: Text(
                        account.username.isEmpty
                            ? '?'
                            : account.username[0].toUpperCase(),
                        style: TextStyle(color: colors.onSecondaryContainer),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(account.username,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge),
                          const SizedBox(height: 2),
                          Text(account.role,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboard(
    BuildContext context,
    AccountSummary account,
    Map<String, List<_ModuleEntry>> groupedEntries,
    List<_ModuleEntry> entries, {
    required bool showSidebar,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final contentMaxWidth = showSidebar ? 1280.0 : 1180.0;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentMaxWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final cardWidth = availableWidth >= 1050
                  ? (availableWidth - 36) / 3
                  : availableWidth >= 650
                      ? (availableWidth - 18) / 2
                      : availableWidth;
              return ListView(
                padding: EdgeInsets.symmetric(
                  horizontal: availableWidth < 600 ? 18 : 30,
                  vertical: 26,
                ),
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              tr(context, 'WORKSPACE OVERVIEW'),
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: Theme.of(context).colorScheme.primary,
                                    letterSpacing: 1.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${tr(context, 'Welcome')}, ${account.username}',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              tr(context, 'Here is your workspace at a glance.'),
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      if (!showSidebar)
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: CircleAvatar(
                            radius: 21,
                            backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                            child: Text(
                              account.username.isEmpty
                                  ? '?'
                                  : account.username[0].toUpperCase(),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.verified_user_outlined,
                            color: Theme.of(context).colorScheme.primary, size: 19),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${tr(context, 'Signed in as')} ${account.role}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        Text(
                          tr(context, 'Access is permission-based'),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 50),
                      child: Center(
                        child: Text(tr(context, 'No modules are available for this account.')),
                      ),
                    ),
                  for (final group in groupedEntries.entries) ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        tr(context, group.key),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    Wrap(
                      spacing: 18,
                      runSpacing: 18,
                      children: <Widget>[
                        for (final entry in group.value)
                          SizedBox(
                            width: cardWidth,
                            child: HomeModuleCard(
                              icon: entry.icon,
                              title: entry.title,
                              subtitle: entry.subtitle,
                              accentColor: entry.color,
                              onTap: entry.onTap,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 26),
                  ],
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Text(
                    tr(context, 'This is a proof-of-concept client. It reads data through the secured ERP API; devices do not connect directly to PostgreSQL.'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _ModuleEntry {
  const _ModuleEntry({
    required this.group,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String group;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
}
