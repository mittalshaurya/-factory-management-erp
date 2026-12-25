# Production final Quality approval gate

## Approved behavior
- Production updates Job Card status/history as stage runs are recorded; stage progress remains visible throughout execution.
- A separate final-completion action is available only after all individually identified finished boxes linked to the Job Card have a latest Quality disposition of `APPROVED`.
- A Job Card with no registered finished boxes, any box with no inspection, or any latest `HELD`/`REJECTED` decision cannot be finally completed.
- Quality remains the owner of inspection decisions/history; Production remains the owner of Job Card status and completion.
- No new table, migration, role, permission or authority is introduced. Reuse existing `production:job-cards:manage` permission.

## Implementation plan
1. Add a read-only Quality → Production completion lookup contract and Quality-owned SQL adapter. Aggregate per-box latest inspection by `production_job_card_reference`; tie-break equal inspection timestamps by inspection UUID.
2. Add Production service completion command. Lock the Job Card row, require at least one registered finished box, require every box's latest decision APPROVED, then mark the Job Card COMPLETED and audit it.
3. Lock the Job Card row during stage recording as well, preventing a stage from being recorded concurrently with final completion. Completed/cancelled Job Cards cannot resume stage recording.
4. Add a separate endpoint using existing `production:job-cards:manage`; expose final completion readiness counts through a read-only endpoint if useful to the existing client.
5. Add unit/integration test source for pending, held, rejected, no boxes, all approved, and post-completion stage rejection.
6. Update cross-module contracts and handover. No tests/builds/CI are run during current CI deferral.