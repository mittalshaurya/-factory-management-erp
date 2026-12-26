-- Department manager roles are available for audited assignment; no user account is assigned automatically.
INSERT INTO roles(code,name) VALUES
 ('PURCHASE_MANAGER','Purchase Manager'),
 ('WAREHOUSE_MANAGER','Warehouse Manager'),
 ('QUALITY_MANAGER','Quality Manager')
ON CONFLICT (code) DO NOTHING;

INSERT INTO role_permissions(role_code,permission_code)
VALUES
 ('PURCHASE_MANAGER','purchases:read'),('PURCHASE_MANAGER','purchases:write'),
 ('WAREHOUSE_MANAGER','warehouse:read'),('WAREHOUSE_MANAGER','warehouse:write'),
 ('QUALITY_MANAGER','quality:read'),('QUALITY_MANAGER','quality:report'),
 ('QUALITY_MANAGER','quality:special-attention:review'),('QUALITY_MANAGER','quality:inward:inspect'),('QUALITY_MANAGER','quality:finished-box:inspect')
ON CONFLICT DO NOTHING;
