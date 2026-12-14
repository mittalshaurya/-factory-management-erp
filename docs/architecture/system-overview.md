# System architecture overview

## Architectural shape

```text
Windows client ─┐
                ├── HTTPS / authenticated API ── Factory-local backend ── PostgreSQL primary
Android client ─┘                                      │
                                                       ├── File/object storage (photos, reports)
                                                       ├── Audit/event history
                                                       └── Async encrypted replication/copy ── Gurgaon

Remote Admin/CEO ── VPN / secure overlay + MFA ── API gateway/backend
```

All clients use the backend API. The database is not directly reachable from employee devices or the public internet.

## Local-first operation

- Normal factory operations use the factory LAN and local server; internet connectivity is not required for LAN users.
- Remote access can temporarily stop during internet outages without stopping local operations.
- A controlled client outbox may queue low-risk entries during a local server/LAN outage.
- Stock allocation, stock movement and approval actions require server validation. They must not silently conflict or create duplicate postings.
- Sync uses idempotent event IDs, record versions and a conflict queue. Server history is authoritative; conflicts require review rather than last-write-wins overwrites.

## Gurgaon copy and recovery

- Factory is the default write primary.
- Gurgaon receives an encrypted asynchronous standby/replica or synchronised copy.
- Failover is deliberate, logged and designed to prevent split-brain.
- Replication does not replace independent backups. Maintain encrypted local and off-site backups and test restoration.
- RPO/RTO, retention and replica-lag targets are measured/approved before the production design is final.

## Security boundaries

- Individual accounts, least-privilege role/department permissions and explicit delegated actions.
- Admin can see/edit/override system-wide; all Admin edits/overrides require audit events and reason.
- MFA for Admin/CEO remote access; revocable sessions and device identity.
- Backend enforces authorisation for every API operation and file attachment.
- Secure password hashing, input validation, rate limiting, TLS, backup encryption and monitored updates.

## Main data domains (not an approved schema)

Identity/roles; customers; Sales Orders; specifications; suppliers; Purchase Orders and receipts; item/reel masters; stock ledger and locations; Job Cards; production stage events and WIP; Quality report types and observations; machine/breakdown/repair/parts; finished stock/batches; dispatch requests/shipments/challans/delivery confirmations; attachments; audit events; approvals and conflict records.

The Miro draft's 15-table proposal is not an approved schema. Design the actual relational model from the workflows and test cases before creating production migrations.
