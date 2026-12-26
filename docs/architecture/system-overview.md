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
- Gurgaon receives an encrypted asynchronous standby/replica or synchronised copy; machine-attachment file objects are intended to be included in the encrypted asynchronous copy.
- File replication must be idempotent, checksum-verifiable and retryable; local operation must continue if Gurgaon is unreachable.
- Failover is deliberate, logged and designed to prevent split-brain.
- Replication does not replace independent encrypted local and off-site backups.
- RPO/RTO, retention, replica lag, file-copy cadence and key custody/rotation operations require approval before production design is final.

## Security boundaries
- Individual accounts, least-privilege role/department permissions and explicit delegated actions.
- Admin edits/overrides require audit events and reason; MFA for Admin/CEO remote access.
- Attachment upload uses existing maintenance:work permission; listing/downloading uses maintenance:read. Files are never statically served. Storage uses opaque server-generated UUID keys and rejects symlinks/path traversal at the object boundary.
- Attachment encryption uses AES-256-GCM with a fresh 96-bit nonce per object and authenticated machine/object/key-version context. Versioned 32-byte keys are read from a factory-local protected key directory; the application does not generate or rotate keys. POSIX deployments reject group/other access on the key directory/files. Non-POSIX deployments must apply equivalent OS ACL protection.
- Key files are provisioned outside the application and must never be committed or stored in PostgreSQL or Notion. Production recovery, off-site escrow/backup, rotation cadence and disaster-recovery procedures remain open and must be defined and tested before production use.
- Secure password hashing, input validation, rate limiting, TLS, backup encryption and monitored updates.

## Main data domains (not an approved schema)
Identity/roles; customers; Sales Orders; specifications; suppliers; Purchase Orders and receipts; item/reel masters; stock ledger and locations; Job Cards; production stage events and WIP; Quality report types and observations; machine/breakdown/repair/parts; finished stock/batches; dispatch requests/shipments/challans/delivery confirmations; attachments; audit events; approvals and conflict records.

The Miro draft's 15-table proposal is not an approved schema. Design the actual relational model from the workflows and test cases before creating production migrations.

## Machine attachment delivery boundary
- Approved first increment: additive V29 metadata schema and migration-test source; file bytes remain outside PostgreSQL.
- Implemented in source: versioned local-file key provider, AES-256-GCM encrypt/decrypt, signature-based JPEG/PNG/PDF detection, bounded multipart upload, local encrypted object write/read, checksum verification, metadata persistence, machine/breakdown association checks, audit event on upload, and authenticated upload/list/download endpoints.
- Initial upload ceiling is configurable (default 15 MiB). The initial signature allow-list is JPEG, PNG and PDF; unsupported formats are rejected. Expand only with deliberate content-detection and validation work.
- Key files are pre-provisioned as exactly 32 raw bytes named VERSION.key in the configured key directory. The object-storage directory must exist and be owner-only on POSIX systems; non-POSIX deployments require equivalent restrictive OS ACLs. Set ERP_ATTACHMENT_KEY_DIRECTORY and ERP_ATTACHMENT_STORAGE_DIRECTORY before enabling the API.
- Not yet delivered: archive endpoint/workflow, key provisioning/rotation/recovery tooling, asynchronous Gurgaon replication worker and restore procedure.
- V29 is committed in source but is not applied to any database. Tests/builds/CI remain deferred; no deployment occurred.
- Replication cadence, retention, RPO/RTO and key recovery/rotation remain operational decisions requiring approval before production enablement.
