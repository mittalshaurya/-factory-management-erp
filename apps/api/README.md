# Factory ERP API

Java 25 / Spring Boot 4.2.0 secured REST API for the local-first Factory ERP.

## First module

Employee & User Management: employee master, individual accounts, role/department permissions, archive/restore, attendance, daily-wage preview, QR identifiers and auditable actions.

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

## Dispatch Management policy slice

The independent `feature/dispatch-management-java` branch currently contains a database-independent Java domain policy and JUnit tests for one physical shipment. It validates:

- Shipment-scoped prior approval for partial dispatch and post-Warehouse-allocation quantity changes.
- Maximum shipment quantity against the Sales order and Warehouse's authoritative allocation.
- Loading gates for the Warehouse allocation reference, transporter/vehicle/driver snapshots, one shipment Delivery Challan reference, and both Quality-owned inspection approvals.
- Critical-failure blocking and the Admin-only critical override; minor failures require Admin/delegate override.
- Exact actual-loaded versus approved-quantity reconciliation before factory-exit completion.
- Sales cancellation plus Warehouse reservation-release references before loading; Admin/delegate approval for in-progress cancellation.
- Dispatch-owned transporter updates remain separate from Sales-owned customer delivery confirmation.

This is a pure policy layer only. It does not provide persistence, REST endpoints, permission assignment, module master data or client screens. No Dispatch database schema or migration has been created. The production database engine remains an open project decision; do not enable Flyway or apply migrations to the user's local/factory database. See `docs/modules/dispatch-management-design.md` and `docs/superpowers/plans/2026-12-21-dispatch-management.md`.

## Security

- Passwords are stored using Spring Security's delegating adaptive password encoder.
- Clients communicate with the API; they never connect directly to PostgreSQL.
- The server binds to loopback by default. Factory LAN access requires a deliberate SERVER_ADDRESS/firewall configuration later.
- Admin-only endpoints are protected by server-side permissions, not hidden UI controls.
- QR payloads are opaque random identifiers and contain no personal details.
- Wage preview uses decimal arithmetic and is not payroll posting or payment processing.
