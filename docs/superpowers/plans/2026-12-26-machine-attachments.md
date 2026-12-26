# Machine Attachments Metadata Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the V29 PostgreSQL metadata schema for machine photos/documents while keeping file bytes on encrypted factory-server storage.

**Architecture:** PostgreSQL stores machine/breakdown references and immutable file metadata only. Binary files are stored by a later factory-local file service; encrypted asynchronous replication to Gurgaon is a later operational increment.

**Tech Stack:** Existing Java 25/Spring Boot API, PostgreSQL 19, Flyway, existing JPA/JdbcTemplate and account/maintenance tables.

**Spec:** docs/superpowers/specs/2026-12-26-machine-attachments-design.md

## Global Constraints

- V29 is additive; do not modify V28 or earlier migrations.
- Do not store binary file content, absolute filesystem paths, encryption keys or secrets in PostgreSQL.
- Do not add permissions or role grants in this migration.
- Every attachment belongs to one machine; a breakdown link is optional and must reference a breakdown for that same machine.
- Preserve all existing machine and breakdown rows; no backfill or deletion.
- Do not apply migrations to any database, merge or deploy.
- Do not run tests/builds/CI while the user's CI-credit deferral remains active; add test source and report verification as deferred.

## Review Focus

- A breakdown ID from a different machine must be rejected by the database, not merely by application validation.
- A NULL breakdown ID must remain valid for machine-level photos/documents.
- A missing uploader or machine must fail FK validation; metadata must not become orphaned.
- Duplicate storage object keys must be rejected.
- Archived metadata must remain queryable for audit; no hard-delete cascade may erase history.

---

### Task 1: Additive V29 attachment metadata migration

**Files:**
- Create: `apps/api/src/main/resources/db/migration/V29__maintenance_machine_attachments.sql`
- Modify: `apps/api/src/test/java/com/factoryerp/maintenance/migration/MachineRegistryMigrationTest.java`

**Interfaces:**
- Table: `maintenance_machine_attachments`.
- Required `machine_id` references `master_machines(id)`.
- Nullable `breakdown_id` references `maintenance_breakdowns(id)` through a composite FK paired with `machine_id`.
- `storage_object_key` is opaque and unique; no filesystem path is persisted.
- Metadata includes original filename, detected media type, size_bytes, sha256_checksum, uploader_account_id, uploaded_at, encryption_key_version, archived_at and archived_by_account_id.
- Add the minimum unique constraint on `maintenance_breakdowns(id, machine_id)` required for the composite FK. Do not change existing row values.

- [ ] Add migration assertions for table/columns, unique storage key, machine/uploader/archive-actor FKs, optional breakdown FK, same-machine composite FK, size/checksum constraints, indexes, and no binary/path/key columns.
- [ ] Record expected RED coverage in the test source; do not run it during the CI-credit deferral.
- [ ] Implement the V29 migration with additive constraints and indexes only; no permission inserts or data backfill.
- [ ] Review SQL against V28 names and PostgreSQL 19 syntax.
- [ ] Commit the migration and migration test source together.

### Task 2: Update durable architecture and handover documentation

**Files:**
- Create: `docs/superpowers/specs/2026-12-26-machine-attachments-design.md`
- Create: `docs/superpowers/plans/2026-12-26-machine-attachments.md`
- Modify: `docs/handover/maintenance-management.md`
- Modify: `docs/architecture/system-overview.md`

**Interfaces:**
- Document factory-local encrypted file storage and encrypted asynchronous off-site copy to Gurgaon.
- State that V29 stores metadata only and is not applied.
- Keep replication cadence, retention, RPO/RTO and key custody as open operational decisions.
- Explicitly mark upload/download API, encryption implementation and replication worker as not yet implemented.

- [ ] Update the Maintenance handover and architecture overview with the approved boundary and remaining implementation work.
- [ ] Re-read the canonical Notion Requirements & Decisions page before recording the approved storage/schema decision; verify the exact saved update.
- [ ] Confirm branch head, changed paths and commit; report tests not run, migration not applied, and no merge/deployment.

## Completion boundary

This plan delivers a source-only metadata migration and its test source plus documentation. It does not deliver a functioning file upload/download capability. That requires a separate implementation increment for secure local file I/O, authenticated API access, encryption and asynchronous replication, with operational retention/recovery/key-custody decisions approved before production use.
