-- Admin is the single top-level authority for the ERP.
-- CEO is not a separate application role; the Admin account receives the
-- interactive factory-wide dashboard and authorised management actions.
-- No separate CEO role or account is created by this migration.

INSERT INTO permissions(code, description)
VALUES ('admin:dashboard:summary:read',
        'View factory-wide dashboard summary aggregates'),
       ('admin:dashboard:activity:read',
        'View factory-wide dashboard activity feed'),
       ('admin:dashboard:operations:read',
        'View factory-wide factory operations, stock, production, dispatch, quality and maintenance dashboard')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions(role_code, permission_code)
VALUES ('ADMIN', 'admin:dashboard:summary:read'),
       ('ADMIN', 'admin:dashboard:activity:read'),
       ('ADMIN', 'admin:dashboard:operations:read')
ON CONFLICT DO NOTHING;
