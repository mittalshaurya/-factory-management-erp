# Sales Management — Handover

**Status date:** 2026-12-21  
**Module:** Sales Management — independent customer-directory increment  
**Branch:** `feature/sales-customer-management-java`  
**Repository:** `mittalshaurya/-factory-management-erp`  
**Specification:** `docs/superpowers/specs/2026-12-21-sales-customer-directory-design.md`  
**Plan:** `docs/superpowers/plans/2026-12-21-sales-customer-directory.md`

## Parallel module ownership

The project is being developed in separate chats/branches. Do not overwrite another workstream.

- Employee & User Management: `feature/employee-user-management-java`
- Master Data & Warehouse Foundation: `feature/master-data-warehouse-foundation`
- Sales Management: this branch, `feature/sales-customer-management-java`

This branch was started from the Employee branch snapshot before the Master Data changes. It is isolated from both active branches. When the Master Data branch has its V2 migration and API contracts ready, integrate/rebase Sales deliberately against the agreed integration branch (expected to be `feature/master-data-warehouse-foundation`), preserving V2 before Sales V3. Do not merge directly to main without coordinating branch order.

## Implemented in this increment

### Backend

- New Flyway migration: `V3__sales_customer_directory.sql`.
- New customer category enum: `CustomerCategory` (`PARAS`, `OTHERS`).
- New JPA entity/table: `SalesCustomer` / `sales_customers`.
- New repository with category, active/inactive and text search filters.
- New transactional service and REST controller.
- Search/list, read-by-ID, create, update and activate/deactivate endpoints.
- Optimistic version field; stale update attempts return conflict rather than overwriting newer data.
- Audit history records actor and before/after state for customer creation, edits and activation-state changes. Reuses the existing `/api/audit/SALES_CUSTOMER/{id}` endpoint.
- No customer seed data, hard-delete route, customer code, GST, contacts, address, rate, discount, credit or terms fields have been invented.

### API contract

| Method | Route | Permission | Purpose |
| --- | --- | --- | --- |
| GET | `/api/sales/customers?category=PARAS|OTHERS&active=true|false&q=...` | `sales:read` | Filter/search customers |
| GET | `/api/sales/customers/{id}` | `sales:read` | Read one customer |
| POST | `/api/sales/customers` | `sales:write` | Create name + category |
| PUT | `/api/sales/customers/{id}` | `sales:write` | Update name/category with expected version |
| PATCH | `/api/sales/customers/{id}/active` | `sales:write` | Activate/deactivate with expected version and optional reason |
| GET | `/api/audit/SALES_CUSTOMER/{id}` | `audit:read` | Read audit history |

Customer fields implemented in this increment: UUID, required trimmed name (maximum 150 chars), category (`PARAS`/`OTHERS`), active/inactive state, server timestamps and optimistic version. Names are not unique because no approved uniqueness rule exists.

### Permission boundary

The detailed Sales role/department matrix is still open. This increment grants `sales:read` and `sales:write` to the existing `ADMIN` role only. A user being in the SALES department does not automatically grant access. Do not add Employee/Sales permissions or new roles without the approved role matrix. The API enforces permissions server-side.

### Installed client proof of concept

Under `poc/flutter-client/` only:

- Separate Paras and Others screens in the home navigation.
- Screens shown only when the account has `sales:read`.
- Add/edit/deactivate/activate controls shown only with `sales:write`.
- Search and Active / Inactive / All filters.
- English and Hindi visible labels.
- API client/model for customer list and mutations.

The production client under `apps/client` remains untouched. The Flutter app is still a disposable POC, not a production release.

## Tests and verification

- Backend integration tests: `apps/api/src/test/java/com/factoryerp/sales/integration/SalesCustomerIntegrationTest.java`.
- PostgreSQL migration assertions: `apps/api/src/test/java/com/factoryerp/employee/migration/PostgreSql19FlywayMigrationTest.java`.
- Flutter customer model tests: `poc/flutter-client/test/sales_customer_models_test.dart`.
- Flutter separate-section widget test: `poc/flutter-client/test/sales_customer_pages_test.dart`.
- Flutter API-client contract test: `poc/flutter-client/test/erp_api_client_test.dart`.

GitHub Actions workflows were updated to include this Sales branch:
- `.github/workflows/employee-api-ci.yml`
- `.github/workflows/flutter-client-poc.yml`

**Verification checkpoint — 2026-12-21:**

- [Employee API CI run 50761881727](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761881727) passed. The workflow explicitly applied V1 and Sales V3 to its disposable PostgreSQL 19 database first, then completed the full Maven suite successfully.
- [Employee API CI run 50761622478](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761622478) passed with 16 tests, zero failures and zero errors. This included all four Sales customer integration tests, the Employee integration tests, wage tests and the PostgreSQL migration test.
- [Flutter client POC run 50761622325](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/50761622325): Flutter analysis and widget/API tests passed on Android and Windows. The Windows debug app build and artifact upload completed successfully. The Android debug APK build was still in progress at the latest status check; its upload is pending. Do not call the full Flutter workflow green until the Android build/upload completes.
- No live factory API round-trip, production deployment or physical Windows/Android device validation is claimed.

The earlier Java runs that failed because the integration tests raced migration setup are superseded by run 50761881727. The API workflow now has an explicit migration-first CI step; normal application configuration still disables Flyway by default.

## Migration safety and integration order

- Sales uses Flyway V3 to leave the planned Master Data V2 version free.
- Apply migrations in order after branch integration: existing V1, Master Data V2 (when supplied by its workstream), then Sales V3.
- The CI workflow uses a disposable PostgreSQL 19 service. It is not the user's local database.
- Local defaults remain `ERP_FLYWAY_ENABLED=false` and `ERP_JPA_DDL_AUTO=none`. This branch has not run a migration against a factory/local database.
- The API README notes that PostgreSQL 19 compatibility with the selected Flyway release must be verified before any real database migration.

## Explicit stop point — Sales Orders need other modules

The customer directory is independent and can be completed now. Do not start a Sales Order schema or pretend the following integrations exist. Resume only when the corresponding approved requirements/contracts are available:

1. **Master Data:** approved item/product/box-specification identifiers and immutable specification-version/snapshot contract. The existing Miro flow mentions a box specification, but the exact Sales order field list and specification details are not yet approved.
2. **Production:** Job Card creation/link API contract and rules for order-to-job conversion.
3. **Warehouse:** authoritative stock-availability/reservation/allocation contract. Sales must not keep its own stock balance or claim dispatch allocations.
4. **Dispatch:** dispatch assignment, challan and shipment status interface. Dispatch remains a separate workflow.

The Miro order-flow reference mentions sales-order number, box specification, quantity and due date. Treat these as source/reference inputs, not a complete approved schema. The actual Sales order form and its fields need to be confirmed before implementation. Also open: whether Paras and Others differ only by separate screens or require different forms/rules; customer identity/contact/billing fields; order numbering; amendment/revision rules; pricing and terms. Do not invent these.

## Next action after the stop point

Once the approved Sales order form and Master Data specification contract are present, write the next Sales Order spec and integration tests first. Then implement a versioned order snapshot and link to Production/Warehouse/Dispatch only through their agreed API contracts. Preserve the existing customer directory and audit records.
