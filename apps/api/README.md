# Factory ERP API

Java 25 / Spring Boot 4.2.0 secured REST API for the local-first Factory ERP.

## Implemented module increments

- Employee & User Management: employee master, individual accounts, role/department permissions, archive/restore, attendance, daily-wage preview, QR identifiers and auditable actions.
- Sales customer directory: separate Paras/Others customer classifications, search, active/inactive state, optimistic updates and audit history. This is a limited Sales increment; Sales Orders and downstream integrations are not yet implemented.

## Configuration

Use environment variables; never put database or user passwords in this file or in source code.

Required for a database connection:
- `DB_URL` (defaults to `jdbc:postgresql://localhost:5432/factory_erp`)
- `DB_USERNAME` (defaults to `postgres`)
- `DB_PASSWORD` (no default)

Safe local defaults:
- `SERVER_ADDRESS=127.0.0.1`
- `SERVER_PORT=8080`
- `ERP_FLYWAY_ENABLED=false`
- `ERP_JPA_DDL_AUTO=none`
- `ERP_BOOTSTRAP_ADMIN_ENABLED=false`

Migrations are deliberately disabled by default. Redgate's current compatibility matrix lists PostgreSQL 12–18, and its PostgreSQL driver page identifies 18 as the verified version; PostgreSQL 19 is not listed. Verify Flyway/PostgreSQL 19 compatibility before enabling migrations or applying them to a database. Do not use Hibernate `update` or `create`.

## Build

From this folder, with JDK 25 and Maven installed:

```powershell
mvn clean test
mvn spring-boot:run
```

When using the Maven Wrapper already generated in the parent working project, run it with the API POM path:

```powershell
.mvnw.cmd -f .\apps\api\pom.xml clean test
.mvnw.cmd -f .\apps\api\pom.xml spring-boot:run
```

The public health check is `GET /api/health`. Other endpoints require an authenticated account.

## Login flow for the installed client

1. Call `GET /api/auth/csrf`; retain the session cookie and CSRF token.
2. Call `POST /api/auth/login` with JSON `username` and `password`, the retained cookie and `X-XSRF-TOKEN` header.
3. Store the returned session cookie securely in the installed client; send the CSRF header with state-changing requests.
4. If `passwordChangeRequired` is true, call `POST /api/auth/change-password` before using other functions.
5. Call `POST /api/auth/logout` to close the session.

## Bootstrap the first administrator

After the migration has been reviewed and successfully applied, set these variables in the same terminal session before starting the application:

- `ERP_BOOTSTRAP_ADMIN_ENABLED=true`
- `ERP_BOOTSTRAP_ADMIN_USERNAME`
- `ERP_BOOTSTRAP_ADMIN_PASSWORD` (at least 14 characters)

The application creates the first ADMIN only if no admin account exists. It does not ship with a default username or password. Turn the bootstrap flag off after the first successful start.

## API surface

- `/api/employees` — employee create/list/view/edit/archive/restore and daily-rate history.
- `/api/accounts` — individual account create/disable/reset.
- `/api/attendance` — attendance create/correct/month history and employee self-history.
- `/api/wages/preview` — non-posting daily-wage calculation.
- `/api/employees/{id}/qr` and `/api/qr/{payload}` — QR issue/reprint/revoke/resolve.
- `/api/audit/{entityType}/{entityId}` — auditable record history for authorised Admins.
- `/api/departments` — active department list for authorised employee-management screens.
- `/api/admin/dashboard/summary` — basic Admin overview of employees, enabled accounts and today's attendance.
- `/api/sales/customers` — Sales customer directory (Paras/Others), available only to accounts with `sales:read` / `sales:write`. In the current increment those permissions are granted to ADMIN only.
- `/api/sales/customers/{id}` — read/update a customer with optimistic version checking.
- `/api/sales/customers/{id}/active` — activate/deactivate a customer without deleting historical references.
- `/api/audit/SALES_CUSTOMER/{id}` — customer audit history for accounts with `audit:read`.

### Sales customer directory scope

Customer master fields in the initial increment are limited to a system UUID, required name, approved category (`PARAS` or `OTHERS`), active state, timestamps and optimistic version. No factory customer data is seeded. Do not add GST, addresses, contacts, rates, credit terms, customer codes or other fields without approved requirements. No hard-delete operation exists.

Sales Orders, box specifications, order amendments, Production Job Card linking, Warehouse stock reservation and Dispatch assignment are deliberately blocked until their approved form details and cross-module API contracts are available. See `docs/handover/sales-management.md` for the exact dependency handoff.

## Security

- Passwords are stored using Spring Security's delegating adaptive password encoder.
- Clients communicate with the API; they never connect directly to PostgreSQL.
- The server binds to loopback by default. Factory LAN access requires a deliberate SERVER_ADDRESS/firewall configuration later.
- Admin-only endpoints are protected by server-side permissions, not hidden UI controls.
- QR payloads are opaque random identifiers and contain no personal details.
- Wage preview uses decimal arithmetic and is not payroll posting or payment processing.
