# System architecture overview

## Architectural shape
```text
Windows client ─┐
                ├── HTTPS / authenticated API ── Factory-local backend ── PostgreSQL primary
Android client ─┘                                      │
                                                       ├── Factory-local encrypted file storage (photos, reports)
                                                       ├── Audit/event history
                                                       └── Async encrypted replication/copy ── Gurgaon

Remote Admin/CEO ── VPN / secure overlay + MFA ── API gateway/backend
```

All clients use the backend API. The database is not directly reachable from employee devices or the public internet.

## Local-first operation
- Normal factory operations use the factory LAN and local server; internet connectivity is not required for LAN users.
- Remote access can temporarily stop during internet outages without stopping local operations.
- A controlled client outbox may queue low-risk entries during a local server/LAN outage.
- Stock allocation, stock movement and approval actions require server validation.
- Sync uses idempotent event IDs, record versions and a conflict queue.
- Machine photos/documents use factory-server local file storage, not PostgreSQL binary columns. The Maintenance API stores encrypted objects locally and persists metadata only in PostgreSQL.

## Gurgaon copy and recovery
- Factory is the default write primary.
- Gurgaon receives an encrypted asynchronous standby/replica or synchronised copy; encrypted attachment objects can be copied to a secured mounted replica directory using the explicit one-shot sync utility.
- The one-shot utility remains available for manual recovery. The near-real-time sender now transfers encrypted attachment objects over the same HTTPS channel before applying their metadata events on Gurgaon, verifies SHA-256, and refuses conflicting existing objects. Running the one-shot utility in reverse remains an option for manual object recovery.
- V30 provides a transactional outbox on the factory primary and an idempotent HTTPS inbound receiver on Gurgaon. Row-level INSERT/UPDATE/DELETE changes are captured in the same transaction as source writes; the sender polls every 1 second by default, retries with capped exponential backoff, and transfers encrypted attachment objects before their metadata events. The intended behaviour is near-real-time, not a guaranteed latency SLA.
- The flow is one-way: factory is the only write-primary; Gurgaon is a synchronised standby/read copy. A database-level read-only guard on Gurgaon rejects local business-table writes while allowing authenticated inbound sync transactions. No bidirectional conflict resolution or automatic failover is implemented.
- Both nodes must have matching migrations and a consistent initial database/attachment seed before enabling delivery. Keep outbound delivery disabled while restoring the consistent factory snapshot. On Gurgaon, pre-seed erp_sync_inbox with the event IDs already represented in that snapshot, then clear the copied source outbox there; subsequent factory commits remain pending and are sent after enablement. Copy encrypted objects and securely provision the corresponding key versions separately. Set ERP_SYNC_REPLICA_READ_ONLY=true on Gurgaon; a database trigger guard rejects local business writes while allowing inbound sync transactions. Schema DDL is not replicated and TRUNCATE is blocked on registered application tables; future table migrations must register the table with erp_sync_register_table. Temporarily disable replica read-only mode using an approved DBA procedure before any migration containing data changes. Outbox events are retained without automatic purge.
- Replication does not replace independent encrypted local and off-site backups.

## Security boundaries
- Individual accounts, least-privilege role/department permissions and explicit delegated actions.
- Admin edits/overrides require audit events and reason; MFA for Admin/CEO remote access.
- Attachment upload and archive use existing maintenance:work permission; listing/downloading uses maintenance:read. Files are never statically served. Storage uses opaque server-generated UUID keys and rejects symlinks/path traversal at the object boundary.
- Attachment encryption uses AES-256-GCM with a fresh 96-bit nonce per object and authenticated machine/object/key-version context. Versioned 32-byte keys are read from a factory-local protected key directory. A provisioning utility generates keys explicitly and refuses overwrites; the application does not generate or rotate keys during normal operation.
- Key files are provisioned outside the application and must never be committed or stored in PostgreSQL or Notion. A controlled internal copy-on-write method can re-encrypt one attachment to a new key version while retaining the previous encrypted object; it has no public endpoint, batch runner or schedule. Key retirement, production recovery, off-site escrow/backup, rotation cadence and disaster-recovery procedures remain open and must be defined and tested before production use.
- Secure password hashing, input validation, rate limiting, TLS, backup encryption and monitored updates.

## Main data domains (not an approved schema)
Identity/roles; customers; Sales Orders; specifications; suppliers; Purchase Orders and receipts; item/reel masters; stock ledger and locations; Job Cards; production stage events and WIP; Quality report types and observations; machine/breakdown/repair/parts; finished stock/batches; dispatch requests/shipments/challans/delivery confirmations; attachments; audit events; approvals and conflict records.

The Miro draft's 15-table proposal is not an approved schema. Design the actual relational model from the workflows and test cases before creating production migrations.

## Machine attachment delivery boundary
- Approved V29 is additive metadata only; file bytes remain outside PostgreSQL.
- Implemented in source: versioned local-file key provider, AES-256-GCM encrypt/decrypt, signature-based JPEG/PNG/PDF detection, bounded multipart upload, local encrypted object write/read, checksum verification, metadata persistence, machine/breakdown association checks, upload/archive audit events, and authenticated upload/list/download/archive endpoints.
- Upload ceiling defaults to 15 MiB and is configurable. Archived files are hidden from ordinary listing/download but their encrypted bytes are retained; no retention deletion is implemented.
- Key provisioning is an explicit utility that creates one new 32-byte versioned key in an existing protected directory, with no overwrite. Secure escrow and recovery remain operator responsibilities.
- AttachmentReplicaSync is an explicit one-shot copy of encrypted object files to an existing mounted replica directory. It does not schedule itself, delete local objects, replicate database metadata, or define remote retention.
- Attachment API routes are disabled by default and require explicit ERP_ATTACHMENTS_ENABLED=true. Do not enable until V29 is applied through an approved deployment, protected directories and keys are provisioned, and recovery controls are tested and approved.
- Required deployment configuration: ERP_ATTACHMENT_KEY_DIRECTORY and ERP_ATTACHMENT_STORAGE_DIRECTORY, with optional ERP_ATTACHMENT_ACTIVE_KEY_VERSION (default v1) and ERP_ATTACHMENT_MAX_BYTES (default 15728640). Key and storage directories must be pre-provisioned and owner-only on POSIX; non-POSIX deployments require equivalent restrictive OS ACLs.
- V29 and V30 are committed in source but are not applied to any database. Tests/builds/CI remain deferred; no deployment occurred.
- Replication cadence, retention, RPO/RTO, remote mount/transport, key recovery/escrow and rotation remain operational decisions requiring approval before production enablement.
