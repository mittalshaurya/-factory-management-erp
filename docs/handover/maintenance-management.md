# Maintenance Management — handover

## Ownership
- Maintenance owns breakdown reports, technician assignment, repair progress, machine-test results and breakdown closure.
- Warehouse remains the sole owner of spare-part stock, reel balances, immutable issues and reversals.
- Production owns Job Cards and stage execution. It consumes Maintenance machine availability through a read-only lookup; Maintenance resolves registered machine identity through the Master Data-owned MachineRegistryLookup port.

## Implemented integration
- Maintenance breakdown reporting, assignment, repair start and machine-test recording are implemented in the backend. A passing machine test closes the breakdown; a failed test leaves it open.
- Maintenance spare-part selection reads Warehouse reel availability filtered to active Master Data items classified SPARE_PART.
- The assigned technician can record actual spare-part usage only while the breakdown is IN_PROGRESS; Warehouse validates the accepted reel balance and posts the immutable issue. Warehouse-authorised users can reverse an original issue with a linked immutable REVERSAL.
- Production stage recording with a machine reference calls MaintenanceMachineAvailabilityLookup. Any breakdown whose status is not CLOSED blocks the stage.
- Maintenance breakdown reporting and Production machine availability share a PostgreSQL transaction-scoped advisory lock on the normalized machine reference.
- V28 adds the Master Data-owned machine registry and Maintenance-owned preventive schedules/inspections; only the Admin-only maintenance:schedule:manage permission is new.

## Machine attachments
- Approved direction is factory-server local file storage, with encrypted files and encrypted asynchronous backup/synchronisation to Gurgaon. V29 adds metadata-only schema: each attachment belongs to a machine and may optionally link to a breakdown belonging to that same machine. Binary content stays outside PostgreSQL.
- Implemented in source: AES-256-GCM encryption/decryption with versioned factory-local key files; content signature detection for JPEG, PNG and PDF; configurable 15 MiB default upload ceiling; local encrypted file storage; SHA-256 integrity verification; metadata persistence; and authenticated upload/list/download/archive endpoints.
- Upload and archive require existing maintenance:work; list/download require maintenance:read. Uploads are linked to a registered machine and, if supplied, a breakdown belonging to that same machine. Upload and archive actions are audited.
- Archive is a soft archive: it records actor/time, removes the attachment from normal listing/download and retains the encrypted object. No automatic deletion or retention policy is implemented.
- Set ERP_ATTACHMENT_KEY_DIRECTORY to a protected key directory containing pre-provisioned 32-byte raw key files named VERSION.key. Set ERP_ATTACHMENT_STORAGE_DIRECTORY to an existing protected object directory. The AttachmentKeyProvisioner utility generates a new key version explicitly and refuses to overwrite an existing version. An internal copy-on-write service method can re-encrypt an individual active or archived attachment to a new version while retaining the old encrypted object; it is not exposed through the API and does not rotate all records automatically. Key retirement, secure off-site escrow/recovery and rotation operations remain operator responsibilities.
- Attachment routes are disabled by default. ERP_ATTACHMENTS_ENABLED=true must not be set until V29 is applied through an approved deployment and key recovery, encrypted backup/restore and operational controls have been defined and tested.
- The AttachmentReplicaSync utility can manually copy already-encrypted UUID-named objects to an existing mounted replica directory. It verifies SHA-256, refuses conflicting destination files, preserves source files, and does not schedule itself or replicate PostgreSQL metadata. Running it in reverse copies encrypted objects back after storage loss; database metadata and required key-version recovery are separate prerequisites. Transport/mount security and database backup/replication remain separate operational responsibilities.
- Initial content allow-list is JPEG, PNG and PDF; unsupported types are rejected. Upload ceiling defaults to 15 MiB and can be changed with ERP_ATTACHMENT_MAX_BYTES. POSIX directories/files are created/rejected with owner-only permissions; non-POSIX deployments require equivalent restrictive OS ACLs.
- Not yet delivered: automated replication worker/schedule, metadata replication coordination, key rotation/re-encryption workflow, escrow/restore tooling, and retention deletion. Replication cadence, retention, RPO/RTO, off-site key recovery and disaster recovery remain open operational decisions. Do not enable production attachment storage until recovery controls are defined and tested.

## Remaining decision-dependent work
- Machine QR registration, Android camera/Windows USB QR lookup, permanent QR printing and preventive schedules/inspection history are implemented in source.
- Machine criticality, downtime KPI definitions and notification thresholds remain open.

## Verification boundary
- V28 and V29 are source-only and unapplied to any database. Attachment crypto/content-type/key-provider/replication/archive test source has been added, but tests/builds/CI have not been run under the current CI-credit deferral. No production deployment occurred.
- Consolidated source branch: integration/full-erp-source-consolidation.

## Master Data machine registry and preventive maintenance — 2026-12-26
- Maintenance consumes the Master Data-owned MachineRegistryLookup port. Machine QR resolution requires authenticated maintenance:read; QR is not an access token.
- V28 adds nullable maintenance_breakdowns.machine_id; legacy machine_reference remains and is not auto-backfilled.
- Machine QR history includes linked breakdowns and legacy breakdowns whose text reference exactly matches immutable machine code. Spare-part usage remains sourced from Warehouse movements.
- Admin alone receives maintenance:schedule:manage. Maintenance users with maintenance:work record immutable PASS/FAIL inspections.
- PASS advances next_due_date by the configured interval. FAIL blocks Production until a later PASS for the same schedule.
- Deactivated machines cannot receive new breakdown reports, inspections, Production stage runs or WIP issues. Their QR and history remain readable.
- V28 is source-only and unapplied. Tests/builds/CI remain deferred.

## Near-real-time factory-to-Gurgaon replication — 2026-12-26

- Approved by the user: implement live or near-live information updates, with implementation autonomy. Factory remains the sole write-primary; Gurgaon receives a one-way synchronised standby/read copy.
- V30 adds `erp_sync_outbox`, `erp_sync_inbox` and `erp_sync_table_registry`. Row triggers capture INSERT/UPDATE/DELETE changes from registered public application tables with primary keys in the same transaction as each source write. A failed source transaction therefore does not publish its row changes.
- Outbound worker polls every 1 second by default, sends batches (default 50, maximum 100) to the Gurgaon internal HTTPS receiver, uses a shared bearer token, idempotent event IDs and exponential retry capped at 5 minutes. It never discards failed events; delivered events are retained.
- Receiver applies registered table changes using the registered primary key, stores an inbox idempotency record and suppresses echo events in the same transaction. The database-level read-only guard rejects local business writes on Gurgaon while allowing inbound replication. Set `ERP_SYNC_REPLICA_READ_ONLY=true` on Gurgaon; the startup initializer activates the guard after the database is restored. Keep the Gurgaon API stopped during the initial restore, then start it with the read-only and inbound settings. The factory sender is the only outbound sender; no bidirectional conflict resolution or automatic failover is implemented.
- Encrypted machine attachment objects are transferred first over HTTPS, with SHA-256 verification and no-overwrite conflict checks; then the metadata event is applied. The Gurgaon attachment storage directory must be separately provisioned and protected.
- `GET /internal/sync/v1/status` (when enabled) reports outbound pending/delivered and inbound received/applied counts/timestamps. Internal routes validate a constant-time shared bearer token. Outbound sender requires HTTPS; ingress must use a trusted TLS certificate and network restrictions.
- Required factory environment: `ERP_SYNC_NODE_ID` (stable UUID), `ERP_SYNC_SHARED_TOKEN`, `ERP_SYNC_OUTBOUND_ENABLED=true`, `ERP_SYNC_REMOTE_BASE_URL=https://...`, optional `ERP_SYNC_POLL_INTERVAL_MS` (default 1000), `ERP_SYNC_BATCH_SIZE` (default 50), `ERP_ATTACHMENT_STORAGE_DIRECTORY`, and `ERP_SYNC_STATUS_ENABLED=true`.
- Required Gurgaon environment: `ERP_SYNC_INBOUND_ENABLED=true`, `ERP_SYNC_REPLICA_READ_ONLY=true`, the same `ERP_SYNC_SHARED_TOKEN`, `ERP_SYNC_ALLOWED_SOURCE_NODE_ID` set to the factory's stable `ERP_SYNC_NODE_ID`, `ERP_SYNC_INBOUND_ATTACHMENT_STORAGE_DIRECTORY`, and `ERP_SYNC_STATUS_ENABLED=true`. Keep Gurgaon outbound disabled. The database trigger guard blocks local business writes but permits inbound replication transactions. Redact Authorization headers from all proxy/application logs.
- Both databases need the same reviewed schema version. The API database role must own the migrated schema or receive explicit DBA grants for sync-table SELECT/INSERT/UPDATE and normal replicated-table DML; V30 adds no grants. Keep outbound delivery disabled while restoring a consistent post-V30 factory database snapshot and copying encrypted attachment objects to Gurgaon. Then pre-seed the Gurgaon inbox with the source event IDs already represented in the snapshot (using the factory node UUID), then clear the copied source outbox on Gurgaon; post-snapshot source changes remain pending on the factory and will be delivered after enablement. Provision corresponding attachment key versions securely on Gurgaon; key files are not sent by replication. Schema DDL is not replicated and TRUNCATE is blocked on registered application tables; future migrations adding public tables must register them via `erp_sync_register_table`.
- Sensitive access/session tokens and secret/key fields are excluded from row snapshots. User password hashes are replicated as hashes to keep account state consistent; plaintext passwords are never stored in the outbox. Restrict Gurgaon database access accordingly.
- No automatic outbox retention, orphan cleanup, key escrow, RPO/RTO or failover policy is introduced. These remain deployment/operations safeguards.
- Source-only boundary: V30 is committed but unapplied; neither node has been configured or deployed; tests/builds/CI remain unexecuted.
