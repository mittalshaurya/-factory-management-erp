-- Explicit, least-privilege Dispatch approval role. No account is automatically assigned.
INSERT INTO roles(code,name) VALUES ('DISPATCH_APPROVER','Dispatch Approver')
ON CONFLICT (code) DO NOTHING;
INSERT INTO role_permissions(role_code,permission_code)
VALUES ('DISPATCH_APPROVER','dispatch:read'),
       ('DISPATCH_APPROVER','dispatch:write'),
       ('DISPATCH_APPROVER','dispatch:approve')
ON CONFLICT DO NOTHING;
