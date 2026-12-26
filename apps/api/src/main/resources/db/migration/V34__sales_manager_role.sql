-- Least-privilege Sales department manager role. No employee account is assigned automatically.
INSERT INTO roles(code,name) VALUES ('SALES_MANAGER','Sales Manager')
ON CONFLICT (code) DO NOTHING;
INSERT INTO role_permissions(role_code,permission_code)
SELECT 'SALES_MANAGER', code FROM permissions
WHERE code IN ('sales:read','sales:write','sales:specifications:read','sales:specifications:write','sales:orders:read','sales:orders:write')
ON CONFLICT DO NOTHING;
