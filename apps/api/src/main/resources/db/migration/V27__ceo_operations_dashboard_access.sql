-- Read-only Chief Executive dashboard access. No user account is assigned automatically.
INSERT INTO roles(code, name)
VALUES ('CEO', 'Chief Executive Officer')
ON CONFLICT (code) DO NOTHING;

INSERT INTO permissions(code, description)
VALUES ('admin:dashboard:operations:read',
        'View consolidated read-only factory operations, stock, production, dispatch, quality and maintenance dashboard')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions(role_code, permission_code)
VALUES ('ADMIN', 'admin:dashboard:operations:read'),
       ('CEO', 'employee:read'),
       ('CEO', 'audit:read'),
       ('CEO', 'admin:dashboard:operations:read')
ON CONFLICT DO NOTHING;
