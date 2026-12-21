# Sales Customer Directory — Implementation Plan

**Date:** 2026-12-21  
**Branch:** `feature/sales-customer-management-java`  
**Spec:** `docs/superpowers/specs/2026-12-21-sales-customer-directory-design.md`

## Constraints

- This branch is isolated from Employee Management and Master Data/Warehouse work.
- Do not edit the other feature branches.
- Preserve V1 and the employee/user module.
- Use Flyway V3 so the migration can be applied after the other workstream's planned Master Data V2 without colliding with it. V3 is independent of V2 but must be integrated in version order.
- Flyway stays disabled by default; only disposable CI PostgreSQL may apply migrations.
- Admin-only `sales:read` / `sales:write` is the temporary safe permission default until a finer permission matrix is approved.
- No customer seed data and no hard deletes.

## Task 1 — API integration tests (RED first)

- [x] Add tests for customer creation, separate category filtering, search, update, deactivation and audit.
- [x] Add a test proving a Sales department EMPLOYEE receives 403 without explicit Sales permissions.
- [x] Add validation tests for blank names and unknown categories.
- [ ] Run disposable PostgreSQL CI and verify the missing endpoint makes the tests fail as expected.

## Task 2 — Persistence and API implementation (GREEN)

- [x] Add `V3__sales_customer_directory.sql` with the customer table and Admin-only permissions.
- [x] Add `CustomerCategory`, `SalesCustomer`, repository, service and controller.
- [x] Apply field validation, deterministic search, optimistic locking and audit snapshots.
- [ ] Run and verify the full Java/Maven integration and unit-test suite against disposable PostgreSQL.

## Task 3 — Handover

- [x] Add `docs/handover/sales-management.md` with contracts, tests, open inputs and precise cross-module blockers.
- [x] Update `apps/api/README.md` with the Sales customer API and scope.
- [x] Update the Flutter POC README with separate Sales customer screens.
- [ ] Check final branch head and confirm Java/PostgreSQL and Flutter Windows/Android CI results.
- [ ] Update the existing canonical Notion project record with durable status.

## Stop point

Complete the customer directory fully. Do not invent or implement the Sales Order schema until the approved order form and item/specification interface are known. Record the minimum required interface from Master Data, Production, Warehouse and Dispatch.

## Client POC increment

- [x] Add Sales customer API model and API client methods.
- [x] Add separate Paras and Others screens with search and status filters.
- [x] Gate navigation and write controls using server-returned permissions.
- [x] Add English/Hindi screen labels and model/API/widget tests.
