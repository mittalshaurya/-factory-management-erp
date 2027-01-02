# Container deployment baseline

This is a packaging and single-host deployment baseline, not a production approval.
It does not configure TLS, VPN, host firewall, backups, monitoring, Gurgaon replication,
secret escrow, or disaster recovery. Complete the checklist in infra/README.md before exposure.

## Build

From the repository root:

```sh
docker compose --env-file infra/.env -f infra/compose.production.yml build api
```

The image builds with Java 25 and runs on a Java 25 JRE as a non-root user.
Image packaging skips tests; CI must run the full test suite separately.

## Initial setup

1. Provision and patch a supported Linux LTS host. Configure firewall and secure administrator access.
2. Install maintained Docker Engine and Compose.
3. Copy infra/.env.example to infra/.env. Replace the database password with a long random value and restrict file permissions (for example chmod 0600).
4. Build and start:

```sh
docker compose --env-file infra/.env -f infra/compose.production.yml build api
docker compose --env-file infra/.env -f infra/compose.production.yml up -d
docker compose --env-file infra/.env -f infra/compose.production.yml ps
```

## Mandatory release gates

- ERP_FLYWAY_ENABLED defaults to false. Do not enable it until migrations V1–V40 pass fresh-install and supported upgrade-path tests on disposable PostgreSQL 19, with reviewed backup and recovery procedures.
- Provision separate least-privilege runtime and migration DB roles before production. The compose baseline uses one configured role and is not final least-privilege configuration.
- API binds to loopback by default. Do not expose it on LAN/public interfaces until TLS/VPN reverse proxy, firewall allow-list and authentication controls are installed and tested.
- Bootstrap the first administrator only through the documented one-time process; disable bootstrap immediately and rotate temporary secrets.
- Attachment volumes are persistent, not backups. Back up encrypted objects and key material separately; test key escrow/recovery before enabling attachments.
- Sync is deliberately disabled. Enable only after both nodes have identical reviewed migrations, TLS, node identity, shared-token provisioning, replica write protection, monitoring and tested recovery/fencing.
- PostgreSQL has no published host port. Never expose it publicly.
- No backup job, monitoring stack, TLS termination or automatic failover is configured here. Do not call this production-ready until these are implemented and evidenced.

## Operations

```sh
docker compose --env-file infra/.env -f infra/compose.production.yml ps
docker compose --env-file infra/.env -f infra/compose.production.yml logs --tail=200 api
docker compose --env-file infra/.env -f infra/compose.production.yml logs --tail=200 db
```

Take and verify a database backup before upgrades. Back up encrypted attachment storage and key material independently. Replication is not a backup.
