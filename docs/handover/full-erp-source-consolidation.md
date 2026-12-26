

## V33 — Dispatch Transport Master registry (2026-12-26)

- Added Dispatch-owned transporter, vehicle and driver master tables with unique transporter codes/vehicle registrations, optional vehicle/driver transporter association, soft deactivation and audit events.
- Added read/create/deactivate API endpoints. A dedicated dispatch:transport:manage permission is Admin-only; no other role is granted automatically.
- Added master-backed shipment transport assignment by IDs. Assignment validates active records and transporter associations, then snapshots master data into the existing shipment fields so historical shipment details do not change when a master record is later edited/deactivated.
- Driver licence/identity document data is deliberately not collected. All three tables are registered for factory-to-Gurgaon replication.
- Source-only; V33 unapplied, tests/builds/CI deferred, no merge/deployment.
