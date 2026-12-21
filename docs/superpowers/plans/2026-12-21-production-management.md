# Production Management — Implementation Plan

**Date:** 2026-12-21  
**Status:** Design-first plan; persistence implementation awaits explicit schema approval.  
**Branch:** `feature/production-management-java`

## Goal

Implement the approved Production workflow as an independently testable Java/Spring Boot module, without coupling it to unfinished Sales, Stock, Quality or Maintenance module branches.

## Sequence

### Phase 1 — approved design and boundary
- [x] Read the canonical Factory ERP requirements and workflow skill.
- [x] Confirm the production workflow and adopted Production/WIP decisions.
- [x] Inspect the shared Employee/User backend base and parallel branch ancestry.
- [x] Create an isolated Production feature branch from the common Employee/User baseline.
- [x] Record module design and implementation plan.
- [x] Obtain explicit approval for the additive Production PostgreSQL schema and persistence layer.

### Phase 2 — schema and persistence (after approval)
- [x] Add the additive Production migration without editing Employee/User tables or other modules' migrations.
- [x] Keep Sales Order, Quality, Warehouse readiness and unfinished master-data identifiers as external references.
- [x] Add JPA entities/repositories with database constraints for non-negative WIP, unique job references and valid operation/unit relationships.
- [ ] Add service/API for reversible linked WIP correction records; do not delete posted movements.
- [ ] Keep Flyway disabled by default in local environments.

### Phase 3 — test-first domain and API
- [x] Write domain unit tests for stage routing, stage-date independence, WIP arithmetic, no-negative issues, bundle size 25, quantity reconciliation and completion-gate predicate.
- [x] Implement domain rules, entities, repositories, services and initial REST endpoints.
- [x] Add REST endpoints with Bean Validation and permission checks.
- [ ] Add disposable PostgreSQL integration tests for migration, constraints, transaction rollback, queries and audit events.
- [x] Do not assign Production permissions to all Employee users; keep module permissions Admin-only until role mapping is approved.

### Phase 4 — documents and handover
- [x] Add an independent Production CI workflow.
- [x] Record exact tests/build results and any unavailable checks (CI run lookup currently returned no runs; no pass is claimed).
- [x] Add a handover note with external references, integration contracts and open factory inputs.
- [ ] Update the canonical Notion requirements page with the completed module branch and evidence after implementation is verified.

## Verification required

- Java 25 / Maven compile and test.
- Focused domain tests and disposable PostgreSQL/Flyway integration tests.
- Permission-denial and audit assertions.
- Confirmation that Flyway remains disabled by default and no local/production database was touched.
- Review that no Sales, Stock, Quality, Maintenance or shared client navigation files were changed.
