-- PROPOSAL: read-only Chief Executive dashboard access. Confirm exact CEO visibility/role scope before applying this migration. No user account is assigned automatically.
INSERT INTO roles(code, name)
VALUES ('CEO', 'Chief Executive Officer')
ON CONFLICT (code) DO NOTHING;

INSERT INTO permissions(code, description)
VALUES ('admin:dashboard:summary:read',
        'View read-only Admin/CEO dashboard summary aggregates'),
       ('admin:dashboard:activity:read',
        'View bounded metadata-only Admin/CEO dashboard activity feed'),
       ('admin:dashboard:operations:read',
        'View consolidated read-only factory operations, stock, production, dispatch, quality and maintenance dashboard')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions(role_code, permission_code)
VALUES ('ADMIN', 'admin:dashboard:summary:read'),
       ('ADMIN', 'admin:dashboard:activity:read'),
       ('ADMIN', 'admin:dashboard:operations:read'),
       ('CEO', 'admin:dashboard:summary:read'),
       ('CEO', 'admin:dashboard:activity:read'),
       ('CEO', 'admin:dashboard:operations:read')
ON CONFLICT DO NOTHING;
