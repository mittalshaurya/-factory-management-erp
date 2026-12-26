

### Dispatch-owned Transport Master registry — V33
- Added reusable Transporter, Vehicle and Driver records owned by Dispatch. Transporter codes and vehicle registration numbers are unique; vehicles and drivers may be associated with a transporter.
- Admin manages creation/deactivation; Dispatch readers can list active and inactive history. Deactivation is soft and historical shipment snapshots remain unchanged.
- A new shipment transport-assignment endpoint accepts master-record IDs, validates all three records are active and rejects vehicle/driver associations that conflict with the selected transporter. It then writes the existing immutable shipment snapshots and references; the legacy snapshot endpoint remains for compatibility.
- No driver licence or identity-document fields were added. V33 registers all three master tables for factory-to-Gurgaon replication.


### Approved baseline decisions clarified — 2026-12-26
- Existing Production Job Cards retain the exact immutable Box Specification and quantity basis captured at creation. A later Sales Order amendment creates a review obligation but does not silently rewrite an active Job Card. The Production Manager acknowledges review; a changed production basis requires a separately created Job Card against the newly approved Sales version, subject to remaining order quantity and existing cancellation/closure controls.
- CEO access is approved for the existing dedicated CEO role and remains strictly read-only: dashboard summary, bounded metadata-only activity and consolidated operations aggregates only. It does not grant Employee records, full Audit access or operational write permissions. No account is automatically assigned; Admin assigns an existing account through the audited role workflow.
