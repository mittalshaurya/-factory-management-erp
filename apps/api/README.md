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

## Near-real-time factory-to-Gurgaon synchronisation

V30 adds a transactional outbox and idempotent inbound event ledger. PostgreSQL row triggers capture committed INSERT/UPDATE/DELETE changes for every registered public application table with a primary key. The outbox row is written in the same database transaction as the business change, so a failed business transaction does not publish a partial event.

The factory is the only write-primary. Gurgaon is a one-way synchronised standby/read copy; do not enable outbound replication from Gurgaon. The receiver applies row snapshots using a strict table/primary-key registry, a per-event inbox ledger and a transaction-local trigger-suppression flag so inbound writes do not echo back into the outbox. Replayed events are idempotent. Outbound delivery polls every 1 second by default, batches up to 50 events, and retries failures with exponential backoff capped at 5 minutes. This is an intended near-real-time target, not a guaranteed latency SLA.

### Factory primary configuration

- `ERP_SYNC_NODE_ID` — stable unique UUID for the factory node.
- `ERP_SYNC_SHARED_TOKEN` — high-entropy shared bearer token of at least 32 characters; keep it in the server's secret store/environment, never in Git or Notion.
- `ERP_SYNC_OUTBOUND_ENABLED=true` — enables the scheduled sender.
- `ERP_SYNC_REMOTE_BASE_URL=https://gurgaon.example.com` — HTTPS origin for the Gurgaon ERP API; certificate validation remains enabled.
- `ERP_SYNC_POLL_INTERVAL_MS=1000` — default polling delay.
- `ERP_SYNC_BATCH_SIZE=50` — maximum batch size (hard-capped at 100).
- `ERP_ATTACHMENT_STORAGE_DIRECTORY` — local encrypted attachment directory; encrypted objects are transferred before their metadata events are applied remotely.
- `ERP_SYNC_STATUS_ENABLED=true` — exposes the authenticated internal status endpoint.

### Gurgaon receiver configuration

- `ERP_SYNC_INBOUND_ENABLED=true` — enables the internal event and encrypted-attachment receiver routes.
- `ERP_SYNC_REPLICA_READ_ONLY=true` — enables database-level protection that rejects all local business-table writes on Gurgaon while allowing authenticated inbound replication events. Do not set this on the factory primary.
- `ERP_SYNC_SHARED_TOKEN` — same high-entropy token as the factory sender.
- `ERP_SYNC_ALLOWED_SOURCE_NODE_ID` — the exact stable factory `ERP_SYNC_NODE_ID`; other source node IDs are rejected.
- `ERP_SYNC_INBOUND_ATTACHMENT_STORAGE_DIRECTORY` — existing protected directory for received encrypted attachment objects; if omitted, it falls back to `ERP_ATTACHMENT_STORAGE_DIRECTORY`. On Gurgaon, set the attachment storage directory to the same protected path for receiver and later recovery.
- `ERP_SYNC_STATUS_ENABLED=true` — enables authenticated sync status.

Both nodes must have the same reviewed schema migrations before enabling sync; the initial full database restore copies the factory's V30 schema to Gurgaon. The API database role must own the migrated schema or be explicitly granted the required SELECT/INSERT/UPDATE privileges on the sync tables and the normal DML privileges on replicated application tables; V30 deliberately adds no database grants. The factory must be the only node with outbound sync enabled. For later migrations, apply the migration to Gurgaon first while outbound is disabled and Gurgaon read-only mode is temporarily lifted by an approved DBA procedure; then apply it to the factory and restore Gurgaon read-only mode before resuming normal delivery. Future table migrations must register new public tables with `erp_sync_register_table`. Protect the Gurgaon database as sensitive ERP data: user password hashes are replicated as hashes (never plaintext passwords), while access/session tokens and secret/key fields are excluded from row snapshots. Use a trusted TLS certificate and network firewall/VPN restrictions around the internal endpoints. The shared token is not a substitute for TLS.

### Initial seed and recovery

Before enabling the sender, apply V30 to the factory database through the approved migration process and keep outbound sync disabled. Stop the Gurgaon API and restore a full, consistent PostgreSQL dump (schema and data, including Flyway history and V30 objects) into a new/empty Gurgaon database. The full dump itself provides the matching schema on Gurgaon; do not pre-create the same schema before a full restore. Copy the factory encrypted attachment directory to the Gurgaon replica directory and provision every required attachment key version securely on Gurgaon; key files are never transferred by the sync worker. After restore, seed the Gurgaon inbox with the source events already represented in the snapshot, replacing the placeholder with the factory's configured node UUID:

```sql
INSERT INTO erp_sync_inbox (event_id, source_node_id, received_at, applied_at)
SELECT event_id, '<factory-node-uuid>'::uuid, created_at, clock_timestamp()
FROM erp_sync_outbox
ON CONFLICT (event_id) DO NOTHING;
TRUNCATE TABLE erp_sync_outbox RESTART IDENTITY;
```

The inbox insert marks pre-snapshot events as already represented by the restored business rows; clearing the copied source outbox on Gurgaon keeps its outbound queue/status empty. Events committed after the dump are not in the restored outbox and remain pending on the factory, so they are delivered after the sender is enabled. Set `ERP_SYNC_REPLICA_READ_ONLY=true` and `ERP_SYNC_INBOUND_ENABLED=true` on Gurgaon, then start its API. The startup initializer enables a database trigger guard: local business-table writes are rejected while the authenticated inbound replication transaction is allowed. Verify row counts, attachment checksums and the latest sync status before enabling the factory sender. Keep the Gurgaon API stopped during restore so the read-only initializer runs after restore. For normal remote access, clients continue to use the factory API through the approved secure remote-access path; Gurgaon remains a passive read-only recovery copy. Do not treat an empty replica as current.

The authenticated status endpoint is `GET /internal/sync/v1/status`; it reports outbound pending/delivered counts, oldest pending event, last delivery, and inbound received/applied counts. Keep an eye on pending age and repeated retry attempts. Delivered outbox events are retained; no automatic purge/retention policy is configured. Failed events retry indefinitely with capped backoff rather than being discarded.

### Important boundaries

- V30 captures row-level INSERT/UPDATE/DELETE events; it does not replicate DDL. TRUNCATE is actively blocked on registered application tables so it cannot silently bypass change capture. Install schema migrations on both nodes before enabling event delivery. Every future migration that adds a public application table with a primary key must call `SELECT erp_sync_register_table('public.new_table'::regclass);`.
- The table registry rejects inbound events for unregistered tables. Event application uses registered primary-key columns and actual destination column metadata; client-supplied identifiers are not used as SQL identifiers.
- The receiver is designed for one-way factory-to-Gurgaon replication. Set ERP_SYNC_REPLICA_READ_ONLY=true on Gurgaon; database triggers reject local business writes while allowing the inbound sync transaction. Do not enable outbound sync on Gurgaon without a separately designed conflict-resolution/failover protocol. Redact Authorization headers from reverse-proxy and application logs.
- Attachment metadata is part of the row stream. For each attachment insert/update event, the sender first transfers the already-encrypted object to Gurgaon and verifies its SHA-256 checksum; only then is the metadata event sent. Old objects are retained; no automatic orphan or retention deletion is configured.
- A consistent database seed/restore, TLS ingress, firewall/VPN, shared-token provisioning, monitoring, backup retention, key escrow and failover rehearsal are deployment tasks. The application defaults keep inbound/outbound sync disabled until explicitly configured.
- This code increment is source-only. V30 has not been applied to either database; sync has not been enabled or deployed; tests/builds/CI have not been run.
