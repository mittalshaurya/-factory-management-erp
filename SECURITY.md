# Security policy

## Scope

This repository is for a private factory management system containing operational, employee, supplier, customer, inventory, quality and maintenance records.

## Handling rules

- Keep the GitHub repository private.
- Never commit `.env` files, access tokens, passwords, private keys, certificates, database dumps, backups or real factory data.
- Use environment variables or a managed secret store for runtime secrets. Provide only redacted `.env.example` placeholders.
- Hash passwords using a current, purpose-built password hashing function. Never store plaintext passwords.
- Enforce authorisation in the backend API; UI hiding is not an access-control boundary.
- Use MFA for Admin/CEO remote access and secure VPN/HTTPS access.
- Keep audit events for record changes, delegated approvals and Admin overrides.
- Apply file upload size/type validation and record-level access checks.
- Encrypt backups and verify restoration regularly. Replication is not a substitute for backup.

## Reporting

Do not submit security reports containing live credentials or personal data in a public issue. Report privately through the repository owner's GitHub security contact/process once configured.
