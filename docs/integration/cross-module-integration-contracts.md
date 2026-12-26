

### Dispatch-owned Transport Master registry — V33
- Added reusable Transporter, Vehicle and Driver records owned by Dispatch. Transporter codes and vehicle registration numbers are unique; vehicles and drivers may be associated with a transporter.
- Admin manages creation/deactivation; Dispatch readers can list active and inactive history. Deactivation is soft and historical shipment snapshots remain unchanged.
- A new shipment transport-assignment endpoint accepts master-record IDs, validates all three records are active and rejects vehicle/driver associations that conflict with the selected transporter. It then writes the existing immutable shipment snapshots and references; the legacy snapshot endpoint remains for compatibility.
- No driver licence or identity-document fields were added. V33 registers all three master tables for factory-to-Gurgaon replication.
