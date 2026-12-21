# Production Management — Implementation Plan

**Date:** 2026-12-21  
**Status:** Initial backend implementation complete; verification and integration hardening in progress.  
**Branch:** `feature/production-management-java`

## Goal

Implement the approved Production workflow as an independently testable Java/Spring Boot module, without coupling it to unfinished Sales, Stock, Quality or Maintenance module branches.

## Sequence

### Phase 1 — approved design and boundary
- [x] Read the canonical Factory ERP requirements and workflow skill.
- [x] Confirm the production workflow and adopted Production/WIP decisions.
- [x] Inspect the shared Employee/User backend base and parallel branch ancestry.
- [x] Create an isolated Production feature branch from the common Employee/User baseline.
- [x] Create and update the module design and implementation plan.
- [x] Obtain explicit approval for the additive Production PostgreSQL schema and persistence layer.

### Phase 2 — schema and persistence
- [x] Add the additive Production V4 migration without editing Employee/User tables or other modules' migrations.
- [x] Keep Sales Order, Quality, Warehouse readiness and unfinished master-data identifiers as external references.
- [x] Add JPA entities/repositories with database constraints for non-negative WIP, unique job references and valid operation/unit relationships.
- [x] Initialize combined WIP balance in the Job Card transaction to prevent first-receipt insert races.
- [x] Add V5 linked, unique WIP reversal reference while preserving original movement rows.
- [x] Keep Flyway disabled by default in local environments.

### Phase 3 — test-first domain and API
- [x] Add domain unit tests for stage routing, WIP arithmetic, bundle size 25, quantity reconciliation and completion-gate predicate.
- [x] Implement domain rules, entities, repositories, services and initial REST endpoints.
- [x] Add REST endpoints with Bean Validation and permission checks.
- [x] Add a daily output report by actual operation date, with totals grouped by stage and unit.
- [x] Add atomic linked WIP reversal endpoint with audit trail and no double reversal.
- [x] Enforce bundling after Pasting/Gluing and rework unit consistency.
- [x] Validate numeric precision, string lengths and safe bundle-count bounds.
- [x] Map lifecycle conflicts to HTTP 409 and missing records to HTTP 404.
- [x] Add disposable PostgreSQL integration tests for migration, WIP transaction semantics, daily output and permission denial.
- [x] Keep Production permissions Admin-only until role mapping is approved.
- [x] Verify CI run #92 executes all PostgreSQL-dependent tests (26 tests passed, zero failures/errors/skips).

### Phase 4 — documents and handover
- [x] Add an independent Production CI workflow.
- [x] Verify Production CI run #92 passed all 26 domain, service, migration and Employee regression tests.
- [x] Add a handover note with external references, integration contracts and open factory inputs.
- [ ] Update canonical Notion requirements page after the corrected PostgreSQL CI run is verified.

## Verification required

- Java 25 / Maven compile and test (verified by CI run #92).
- PostgreSQL 19 disposable Flyway migration including V1, V4 and V5 (verified by CI run #92).
- Production WIP integration tests for receipt, issue, reversal, duplicate prevention, rollback, audit, daily output and permission denial (verified by CI run #92).
- Permission-denial and audit assertions.
- Confirmation that Flyway remains disabled by default and no local/production database was touched.
- Review that no Sales, Stock, Quality, Maintenance or shared client navigation files were changed.
