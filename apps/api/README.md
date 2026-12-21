# Factory ERP API

Java 25 / Spring Boot 4.2.0 secured REST API for the local-first Factory ERP.

## First module

Employee & User Management: employee master, individual accounts, role/department permissions, archive/restore, attendance, daily-wage preview, QR identifiers and auditable actions.

## Purchases module

Purchases Management is being developed independently on the `feature/purchase-management-java` branch.

- `/api/purchases/suppliers` — supplier create/list/detail/update and active/inactive control.
- `/api/purchases/orders` — purchase-order create/list/detail with categorised line items.
- `/api/purchases/receipts` — goods-receipt create/list/detail, with cumulative received and outstanding quantities.

All Purchases endpoints require an authenticated account and the corresponding `purchases:read` or `purchases:write` permission. The initial migration grants these permissions to ADMIN only; department-role grants remain an open access-matrix decision. Purchases stores received-goods records only. It does not post stock balances or Warehouse movements.

See `docs/modules/purchase-management-design.md` and `docs/handover/purchase-management.md` for scope and handover status.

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

Migrations are deliberately disabled by default. Verify Flyway/PostgreSQL 19 compatibility before enabling migrations or applying them to a non-disposable database. Do not use Hibernate `update` or `create`.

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

## Security

- Passwords are stored using Spring Security's delegating adaptive password encoder.
- Clients communicate with the API; they never connect directly to PostgreSQL.
- The server binds to loopback by default. Factory LAN access requires a deliberate SERVER_ADDRESS/firewall configuration later.
- Admin-only endpoints are protected by server-side permissions, not hidden UI controls.
- QR payloads are opaque random identifiers and contain no personal details.
- Wage preview uses decimal arithmetic and is not payroll posting or payment processing.
