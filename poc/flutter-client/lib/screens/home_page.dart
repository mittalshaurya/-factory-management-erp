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
import 'dispatch_pages.dart';
import 'production_pages.dart' show ProductionHomePage;
import 'purchases_pages.dart';
import 'sales_customer_pages.dart';
import 'sales_order_pages.dart';
import 'admin_audit_explorer_page.dart';
import 'quality_management_pages.dart';
import 'maintenance_pages.dart';

class HomePage extends StatelessWidget {
  const HomePage({required this.auth, super.key});
  final AuthController auth;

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
    final bool canReadPurchases = account.hasPermission('purchases:read');
    final bool canWritePurchases = account.hasPermission('purchases:write');
    final bool canReadSales = account.hasPermission('sales:read');
    final bool canReadSalesOrders = account.hasPermission('sales:orders:read');
    final bool canWriteSalesOrders = account.hasPermission('sales:orders:write');
    final bool canReadBoxSpecifications = account.hasPermission('sales:specifications:read');
    final bool canWriteBoxSpecifications = account.hasPermission('sales:specifications:write');
    final bool canReadDispatch = account.hasPermission('dispatch:read');
    final bool canWriteDispatch = account.hasPermission('dispatch:write');
    final bool canReadQuality = account.hasPermission('quality:read');
    final bool canApproveDispatch = account.hasPermission('dispatch:approve');
    final bool canReadProduction = account.hasPermission('production:read');
    final bool canAccessMaintenance = account.permissions.any((permission) => permission.startsWith('maintenance:'));
    final bool canManageProduction = account.hasPermission('production:job-cards:manage');
    final bool canAccessQuality = account.permissions.any((permission) => permission.startsWith('quality:'));
    final bool canWriteSales = account.hasPermission('sales:write');
    final bool canManageQr = account.hasPermission('qr:manage');
    final bool canReadAttendance = account.hasPermission('attendance:read');
    final bool canWriteAttendance = account.hasPermission('attendance:write') && canReadEmployees;
    final bool canPreviewWages = account.hasPermission('wage:preview') && canReadEmployees;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Factory ERP')),
        actions: <Widget>[const LanguageMenuButton(), 
          IconButton(tooltip: tr(context, 'Sign out'), onPressed: auth.busy ? null : auth.signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(radius: 28, child: Text(account.username.isEmpty ? '?' : account.username[0].toUpperCase())),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('${tr(context, 'Welcome')}, ${account.username}', style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text('${tr(context, 'Role')}: ${account.role}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (canReadSales || canReadSalesOrders || canReadBoxSpecifications) ...[
                const SizedBox(height: 16),
                Text(tr(context, 'Sales Management'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (canReadSales) ...<Widget>[
                  _HomeAction(
                    icon: Icons.storefront_outlined,
                    title: tr(context, 'Paras customers'),
                    subtitle: tr(context, 'Manage Paras customer records.'),
                    onTap: () => _open(context, SalesCustomerSectionPage(
                      api: auth.api, category: 'PARAS', canWrite: canWriteSales,
                    )),
                  ),
                  _HomeAction(
                    icon: Icons.business_outlined,
                    title: tr(context, 'Others customers'),
                    subtitle: tr(context, 'Manage Others customer records.'),
                    onTap: () => _open(context, SalesCustomerSectionPage(
                      api: auth.api, category: 'OTHERS', canWrite: canWriteSales,
                    )),
                  ),
                ],
                if (canReadSalesOrders) ...<Widget>[
                  _HomeAction(
                    icon: Icons.receipt_long_outlined,
                    title: tr(context, 'Paras Sales Orders'),
                    subtitle: tr(context, 'Manage Paras customer orders and revisions.'),
                    onTap: () => _open(context, SalesOrdersPage(
                      api: auth.api, group: 'PARAS', canWrite: canWriteSalesOrders)),
                  ),
                  _HomeAction(
                    icon: Icons.receipt_long_outlined,
                    title: tr(context, 'Others Sales Orders'),
                    subtitle: tr(context, 'Manage Others customer orders and revisions.'),
                    onTap: () => _open(context, SalesOrdersPage(
                      api: auth.api, group: 'OTHERS', canWrite: canWriteSalesOrders)),
                  ),
                ],
                if (canReadBoxSpecifications)
                  _HomeAction(
                    icon: Icons.inventory_2_outlined,
                    title: tr(context, 'Box Specifications'),
                    subtitle: tr(context, 'Maintain reusable, versioned box specifications.'),
                    onTap: () => _open(context, BoxSpecificationsPage(api: auth.api, canWrite: canWriteBoxSpecifications)),
                  ),
              ],
              if (canAccessQuality) ...[
                const SizedBox(height: 16),
                Text(tr(context, 'Quality Management'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _HomeAction(
                  icon: Icons.fact_check_outlined,
                  title: tr(context, 'Quality Management'),
                  subtitle: tr(context, 'Review inspection reports, instruments and pending inward checks.'),
                  onTap: () => _open(context, QualityManagementPage(
                    api: auth.api,
                    permissions: account.permissions.toSet(),
                  )),
                ),
              ],
              Text(tr(context, 'Employee & User Management'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (canReadEmployees)
                _HomeAction(
                  icon: Icons.groups_outlined,
                  title: tr(context, 'Employee directory'),
                  subtitle: tr(context, 'Search and view active or archived employee records.'),
                  onTap: () => _open(context, EmployeeDirectoryPage(
                    api: auth.api,
                    canWrite: canWriteEmployees,
                    canManageQr: canManageQr,
                    canPreviewWage: canPreviewWages,
                  )),
                ),
              if (account.employeeId != null) ...[
                _HomeAction(
                  icon: Icons.badge_outlined,
                  title: tr(context, 'My employee profile'),
                  subtitle: tr(context, 'View the employee record linked to this login.'),
                  onTap: () => _open(context, EmployeeProfilePage(api: auth.api, isOwnProfile: true, canPreviewWage: canPreviewWages)),
                ),
                _HomeAction(
                  icon: Icons.event_note_outlined,
                  title: tr(context, 'My attendance'),
                  subtitle: tr(context, 'View your monthly attendance history.'),
                  onTap: () => _open(context, MyAttendancePage(api: auth.api)),
                ),
              ],
              if (canReadAttendance)
                _HomeAction(
                  icon: Icons.fact_check_outlined,
                  title: tr(context, 'Attendance register'),
                  subtitle: canWriteAttendance
                      ? 'Record attendance and correct existing entries.'
                      : 'View attendance records by month.',
                  onTap: () => _open(context, AttendanceRegisterPage(api: auth.api, canWrite: canWriteAttendance)),
                ),
              if (canPreviewWages)
                _HomeAction(
                  icon: Icons.payments_outlined,
                  title: tr(context, 'Daily-wage preview'),
                  subtitle: tr(context, 'Preview monthly attendance-based wages; no payments are processed.'),
                  onTap: () => _open(context, WagePreviewPage(api: auth.api)),
                ),
              if (account.hasPermission('admin:dashboard:operations:read'))
                _HomeAction(
                  icon: Icons.dashboard_outlined,
                  title: tr(context, 'Factory management dashboard'),
                  subtitle: tr(context, 'Consolidated read-only factory overview for Admin and CEO.'),
                  onTap: () => _open(context, AdminDashboardPage(api: auth.api)),
                ),
              if (canReadPurchases) ...[
                const SizedBox(height: 16),
                Text(tr(context, 'Purchases Management'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _HomeAction(
                  icon: Icons.shopping_cart_outlined,
                  title: tr(context, 'Purchases Management'),
                  subtitle: tr(context, 'Manage suppliers, purchase orders and goods receipts.'),
                  onTap: () => _open(context, PurchasesHomePage(api: auth.api, canWrite: canWritePurchases)),
                ),
              ],


              if (canReadProduction) ...[
                const SizedBox(height: 16),
                Text(tr(context, 'Production Management'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _HomeAction(
                  icon: Icons.precision_manufacturing_outlined,
                  title: tr(context, 'Production Management'),
                  subtitle: tr(context, 'Manage Job Cards and review Warehouse material issues before confirming readiness.'),
                  onTap: () => _open(context, ProductionHomePage(
                    api: auth.api, canManage: canManageProduction, canReadQuality: canReadQuality,
                    canDecideCancellations: account.hasPermission('production:sales-order-cancellation:decide'),
                    canTransferWip: account.hasPermission('production:wip:buffer-transfer'),
                  )),
                ),
              ],
              if (canAccessMaintenance) ...[
                const SizedBox(height: 16),
                Text(tr(context, 'Maintenance Management'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _HomeAction(
                  icon: Icons.build_outlined,
                  title: tr(context, 'Maintenance Management'),
                  subtitle: tr(context, 'Report breakdowns, assign technicians, record repairs and spare parts.'),
                  onTap: () => _open(context, MaintenanceHomePage(
                    api: auth.api, permissions: account.permissions.toSet(),
                  )),
                ),
              ],
              if (canReadDispatch) ...[
                const SizedBox(height: 16),
                Text(tr(context, 'Dispatch Management'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                _HomeAction(
                  icon: Icons.local_shipping_outlined,
                  title: tr(context, 'Dispatch Management'),
                  subtitle: tr(context, 'Manage shipment readiness, Quality PDI, QR box loading and factory exit.'),
                  onTap: () => _open(context, DispatchHomePage(
                    api: auth.api, canWrite: canWriteDispatch, canReadQuality: canReadQuality, canApprove: canApproveDispatch,
                  )),
                ),
              ],
              if (canManageAccounts || canReadMasterData || canReadWarehouse || account.hasPermission('audit:read')) ...[
                const SizedBox(height: 16),
                Text(tr(context, 'Administration'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (canManageAccounts)
                  _HomeAction(
                    icon: Icons.manage_accounts_outlined,
                    title: tr(context, 'Account administration'),
                    subtitle: tr(context, 'Create employee logins, disable or enable access, and reset passwords.'),
                    onTap: () => _open(context, AccountAdministrationPage(api: auth.api)),
                  ),
                if (canReadMasterData)
                  _HomeAction(
                    icon: Icons.inventory_2_outlined,
                    title: tr(context, 'Master Data'),
                    subtitle: tr(context, 'Manage units, item specifications and storage locations.'),
                    onTap: () => _open(context, MasterDataHomePage(api: auth.api, canWrite: canWriteMasterData)),
                  ),
                if (canReadWarehouse)
                  _HomeAction(
                    icon: Icons.warehouse_outlined,
                    title: tr(context, 'Warehouse Management'),
                    subtitle: tr(context, 'View stock, transfers, physical inward checks and stocktakes.'),
                    onTap: () => _open(context, WarehouseHomePage(api: auth.api, canWrite: canWriteWarehouse)),
                  ),
                if (account.hasPermission('audit:read'))
                  _HomeAction(
                    icon: Icons.manage_search,
                    title: tr(context, 'Audit explorer'),
                    subtitle: tr(context, 'Search the system activity history and review who changed records.'),
                    onTap: () => _open(context, AdminAuditExplorerPage(api: auth.api)),
                  ),
              ],
              const SizedBox(height: 16),
              Text(tr(context, 'Proof-of-concept tools'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (canReadEmployees)
                _HomeAction(
                  icon: Icons.qr_code_scanner,
                  title: tr(context, 'QR scanner and print tools'),
                  subtitle: tr(context, 'Resolve employee QR codes and open the print tools.'),
                  onTap: () => _open(context, ScannerToolsPage(api: auth.api)),
                ),
              const SizedBox(height: 18),
              Text(
                'This POC reads employee data from the secured API. Client devices do not connect directly to PostgreSQL.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, size: 28),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}
