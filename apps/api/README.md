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

## Machine attachment storage

The Maintenance API exposes these routes:
- `POST /api/maintenance/machines/{machineId}/attachments` — multipart field `file`, optional `breakdownId`; requires `maintenance:work`.
- `GET /api/maintenance/machines/{machineId}/attachments` — list active metadata; requires `maintenance:read`.
- `GET /api/maintenance/machines/{machineId}/attachments/{attachmentId}/content` — authenticated download; requires `maintenance:read`.
- `POST /api/maintenance/machines/{machineId}/attachments/{attachmentId}/archive` — soft archive and audit; requires `maintenance:work`. The encrypted object is retained; archive does not delete bytes.

Configuration:
- `ERP_ATTACHMENTS_ENABLED` — explicitly enables the attachment API routes (default `false`). Keep disabled until V29 has been separately applied, protected directories and keys are provisioned, backup/restore is tested, and production recovery controls are approved.
- `ERP_ATTACHMENT_KEY_DIRECTORY` — existing owner-only directory containing versioned raw 32-byte AES keys named `VERSION.key`.
- `ERP_ATTACHMENT_STORAGE_DIRECTORY` — existing owner-only directory for encrypted UUID-named objects.
- `ERP_ATTACHMENT_ACTIVE_KEY_VERSION` — active version used for new uploads (default `v1`).
- `ERP_ATTACHMENT_MAX_BYTES` — maximum plaintext size (default 15728640 bytes / 15 MiB).
- `ERP_ATTACHMENT_MULTIPART_MAX_FILE_SIZE` and `ERP_ATTACHMENT_MULTIPART_MAX_REQUEST_SIZE` — Spring multipart parser ceilings (defaults 16 MiB and 17 MiB). If increasing the plaintext ceiling above the default, increase both parser limits accordingly; keep request size above file size.

The initial detected content allow-list is JPEG, PNG and PDF. Client MIME headers are not trusted. On POSIX systems, key and object directories and their files must deny group/other access; object/key files are created owner-only. Non-POSIX deployments must enforce equivalent OS ACLs before enabling the service. Never expose either directory through static web serving. Keep the key directory and storage directory outside the repository and PostgreSQL.

### Key provisioning

`AttachmentKeyProvisioner` is an explicit one-time utility. It requires an existing owner-only key directory and a version identifier; it creates a fresh 32-byte key file with owner-only POSIX permissions, refuses to overwrite a version, and never prints key material. The server administrator must securely escrow and back up each key outside the factory server before production use. Loss of a key makes its dependent encrypted objects unrecoverable. A service-level copy-on-write re-encryption method is also present for controlled internal use; it retains the prior encrypted object and is not exposed as an API or automatic batch/schedule. The utility does not implement escrow, rotation scheduling or recovery.

### Gurgaon encrypted object copy

`AttachmentReplicaSync` is an explicit one-shot utility for copying already-encrypted `.enc` objects from the local object directory to an existing mounted replica directory. It validates UUID object names, directory/file permissions, checks SHA-256, refuses conflicting existing objects, and never deletes local objects or remote files. It does not schedule itself and does not replicate PostgreSQL metadata; database backup/replication must be handled separately. Running the same utility with the replica directory as the source and the local directory as the destination copies encrypted objects back after storage loss; restore of the database metadata and required key versions is a separate prerequisite. The mounted destination and its transport must be secured by deployment operations. No cadence, retention, RPO/RTO or failover behaviour is configured by this utility.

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
