# Machine Attachments — Design

**Date:** 2026-12-26  
**Status:** Approved design; first increment scoped to V29 metadata schema, migration coverage and documentation.

## Intent

Allow authorised Maintenance users to attach machine photos and documents to the permanent machine record, and optionally associate an attachment with a specific breakdown. Files must remain available on the factory network and be included in the encrypted off-site copy to Gurgaon without placing binary content in PostgreSQL.

## Approved decisions

- Binary files are stored on the factory server's local file storage, not as PostgreSQL BLOBs.
- Files are encrypted at rest before being written. Encryption keys are supplied through deployment secrets/configuration and are never committed to the repository or stored in Notion.
- Encrypted file copies are designed for asynchronous backup/synchronisation to Gurgaon.
- V29 is an additive metadata migration. It is not applied to any database as part of this source change.
- Attachment records belong to a machine and may optionally reference a breakdown belonging to that same machine.
- This first increment includes only the metadata schema, migration-level test source and documentation. Upload/download API, encryption implementation and replication worker are subsequent increments.

## Approaches considered

1. **Store file bytes in PostgreSQL.** Simplifies transactional metadata/content handling, but grows the operational database and conflicts with the approved factory-server file-storage direction. Rejected.
2. **Store files on the factory server and metadata in PostgreSQL.** Keeps binary content out of the database, supports factory-LAN operation, and allows encrypted off-site copying. Chosen.
3. **Use an external cloud object-storage service.** Adds an external service/network dependency and changes the approved local-first deployment assumptions. Rejected for this increment.

## Metadata model

Create one `maintenance_machine_attachments` table in V29 with:

- UUID primary key.
- Required FK to `master_machines(id)`.
- Optional FK to `maintenance_breakdowns(id)`.
- Opaque, server-generated storage object key (never a user-supplied path).
- Original filename for display only.
- Detected media type, byte size and SHA-256 content checksum.
- Uploader account FK and upload timestamp.
- Encryption key version identifier (not key material).
- Archive state and archive timestamp/actor fields.
- Database constraint ensuring that a supplied breakdown belongs to the same machine as the attachment, using a composite unique key/FK on breakdown ID and machine ID. The existing breakdown table receives only the minimum additive uniqueness support needed for this invariant.

No binary content, absolute filesystem path, encryption key or secret is stored in PostgreSQL. Attachment records are archived rather than hard-deleted. The metadata is an index and audit reference; it does not imply that the binary upload subsystem is already implemented.

## Security and file handling requirements for the later file-service increment

- Generate an opaque UUID-based storage key on the server; never derive a filesystem path from a supplied filename or request path.
- Resolve storage only beneath a configured factory-local root; reject path traversal and symlink escapes.
- Validate detected file content against an explicit allow-list, not just the client-supplied MIME type. Reject executable and unsupported content.
- Enforce a configurable upload-size ceiling and stream uploads rather than buffering unbounded files.
- Encrypt with authenticated encryption (AES-256-GCM or an equivalently reviewed authenticated-encryption construction); use a key identifier/version so rotation is possible. Never log keys or file contents.
- Serve downloads only through authenticated, permission-checked API endpoints; do not expose the storage directory as static web content.
- Verify checksum after write and after replication. Keep local source files available if Gurgaon is unreachable.
- Replication is asynchronous, idempotent and retryable. Do not delete local files based solely on a remote acknowledgement.
- Retention, retry cadence, RPO/RTO, key custody/rotation operations and disaster-recovery procedure remain operational decisions to approve before production enablement.

## Permissions

The metadata migration does not grant new permissions. The subsequent API increment must use the existing Maintenance permission model: Maintenance read permission for listing/downloading and Maintenance work permission for uploading, subject to existing project authorisation conventions. Any new permission or role grant requires separate approval.

## Non-goals

- Applying V29 to any database, merging or deploying.
- Implementing upload/download endpoints, file encryption, background replication or a new cloud dependency in this first increment.
- Setting an unapproved replication interval, retention period, RPO/RTO or key-management provider.
- Deleting or rewriting existing machine or breakdown records.

## Verification boundary

Add migration-test source covering table/column/index/FK/check constraints, optional breakdown linkage, same-machine enforcement, uploader FK, and absence of binary-content columns. Tests/builds/CI remain deferred while the user's CI-credit deferral is active. The migration is source-only until separately applied through an approved deployment procedure.
