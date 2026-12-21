-- Dedicated least-privilege role for employees assigned to Maintenance.
-- Account creation remains an Admin-controlled Employee/User Management operation.
INSERT INTO roles (code, name)
VALUES ('MAINTENANCE_TECHNICIAN', 'Maintenance Technician');

-- Technicians can view breakdowns and perform repair/test work.
-- Reporting and technician assignment remain Admin/operator responsibilities.
INSERT INTO role_permissions (role_code, permission_code)
SELECT 'MAINTENANCE_TECHNICIAN', code
FROM permissions
WHERE code IN ('maintenance:read', 'maintenance:work');
