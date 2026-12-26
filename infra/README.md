# Infrastructure readiness and operations

This document records the approved infrastructure direction and the work still required. It is a planning checklist, not an installation script or approval to expose services.

## Approved direction

- The factory-local Linux LTS host is the write-primary application/database environment.
- Factory Windows and Android clients communicate with the secured API over the factory LAN.
- Remote access is through a secured VPN/HTTPS boundary; PostgreSQL is never public.
- Gurgaon is an encrypted, asynchronous, one-way standby/read copy. It is not a second write-primary.
- Backups are separate from replication. Replication alone is not a backup.
- Exact hardware, provider, network addressing, hosting, RPO/RTO and failover operating procedures remain to be confirmed.

## Readiness checklist

### Factory host and local network

- [ ] Select and document the Linux LTS distribution/version and supported update policy.
- [ ] Confirm server CPU, RAM, storage layout, filesystem, disk redundancy and growth headroom from measured workload.
- [ ] Confirm UPS capacity, shutdown signalling and tested runtime.
- [ ] Reserve the factory LAN address and document DNS/name resolution without committing sensitive addresses here.
- [ ] Restrict API ingress to approved LAN/VPN sources; keep PostgreSQL bound to trusted interfaces only.
- [ ] Define host firewall rules, administrator access, SSH policy and patching responsibility.
- [ ] Verify application restart behaviour, service supervision, disk-space alerts and clock/time-zone configuration.

### TLS, remote access and identity

- [ ] Select the VPN topology and approved remote-user/device enrolment process.
- [ ] Obtain and automate renewal of trusted TLS certificates for the API endpoint.
- [ ] Enforce HTTPS for remote access and internal sync traffic; do not disable certificate validation.
- [ ] Decide the MFA method and recovery process for remote Admin/CEO access.
- [ ] Define account revocation, lost-device response and remote-access review cadence.
- [ ] Confirm that the database port is not reachable from the public internet.

### PostgreSQL and application configuration

- [ ] Provision PostgreSQL 19 on the factory host and record the supported minor-version/update policy.
- [ ] Create separate least-privilege database roles for application runtime, migration execution, backup and operational administration.
- [ ] Review required grants for the transactional outbox/inbox and replica receiver; V30 intentionally does not create environment-specific grants.
- [ ] Apply reviewed Flyway migrations only after fresh-database and upgrade-path tests pass.
- [ ] Keep bootstrap-admin mode disabled after initial account creation.
- [ ] Store passwords, sync tokens and encryption keys in an approved secret store or protected environment configuration, never in Git or Notion.
- [ ] Define log retention, redaction, access and alerting; do not log passwords, session tokens or attachment plaintext.

### Gurgaon standby and replication

- [ ] Confirm Gurgaon hosting, physical/cloud location, data residency and access ownership.
- [ ] Provision a separate PostgreSQL environment and protected encrypted-attachment storage.
- [ ] Establish stable unique node IDs and provision the shared sync token out-of-band.
- [ ] Restore a consistent factory seed backup to Gurgaon before enabling inbound replication.
- [ ] Apply matching reviewed migrations to Gurgaon and factory in the documented order.
- [ ] Verify Gurgaon database-level read-only protection and authenticated inbound-only routes.
- [ ] Verify factory is the only node with outbound sync enabled.
- [ ] Measure replication lag, backlog, retry behaviour, replay idempotency and attachment transfer ordering.
- [ ] Document the manual failover decision, fencing of the former primary, DNS/network cutover and return-to-primary process. Never allow split-brain writes.

### Backups, restore and disaster recovery

- [ ] Select backup frequency, retention, encryption and off-site destination.
- [ ] Include database, Flyway history, encrypted attachment objects and required configuration/key-recovery material.
- [ ] Keep backup credentials and encryption keys separate from the backup payload.
- [ ] Define and approve RPO/RTO targets; do not infer them from the one-second sync polling default.
- [ ] Perform a clean restore into an isolated environment and verify record counts, constraints, attachments and application startup.
- [ ] Perform a documented recovery exercise and record measured restore time and data-loss window.
- [ ] Define backup-failure alerts and periodic restore-test ownership.

### Monitoring and operations

- [ ] Monitor host availability, disk space, CPU/RAM, PostgreSQL health, API health and TLS expiry.
- [ ] Monitor sync sender/receiver health, oldest pending event, retry backlog and attachment backlog.
- [ ] Alert on failed backups, failed migrations, repeated authentication failures and unexpected replica writes.
- [ ] Define incident contacts, escalation, maintenance windows and change records.
- [ ] Keep operational runbooks versioned; do not store live credentials, keys, personal data or raw production dumps in this repository.

## Configuration reference

The exact environment-variable names and factory/Gurgaon roles are documented in `apps/api/README.md`. Values must be supplied through the deployment secret/configuration mechanism. Example hostnames and placeholder domains in documentation are not real endpoints.

## Release gate

Infrastructure is not ready merely because the backend source exists. Do not expose the service, enable outbound replication, promote Gurgaon, or declare disaster recovery ready until the applicable checklist items have been implemented and evidenced.
