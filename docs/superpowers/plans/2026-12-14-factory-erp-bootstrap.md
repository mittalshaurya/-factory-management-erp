# Factory ERP Repository Bootstrap Implementation Plan

> **For agentic workers:** This bootstrap plan creates documentation and repository hygiene only. It does not implement product behaviour.

**Goal:** Establish a secure, reviewable repository baseline for the Factory ERP.

**Architecture:** Use a monorepo layout with separate API and Flutter client areas, shared docs, infrastructure notes and acceptance tests. The factory-local API remains the only database access path; product code begins after the technology proof of concept.

**Tech Stack:** Working direction: Python/FastAPI, PostgreSQL and Flutter for Windows/Android, subject to the POC gates.

**Spec:** `docs/superpowers/specs/2026-12-14-factory-erp-bootstrap-design.md`

## Global Constraints

- Private repository; no secrets, credentials, real backups or production data.
- Installed Windows and Android clients; factory LAN operation during internet outages.
- Clients communicate only through the secured backend API.
- Individual accounts, role/department permissions, full Admin audit and override authority.
- Quality forms remain distinct and source-faithful.
- No production code or schema is created in this bootstrap.

## Review Focus

- Documentation must not turn proposed technology into a claim of tested deployment.
- Source workbook examples must not be mistaken for current calibration or numeric standards.
- Miro's 15-table diagram must not be copied as the approved schema.
- Admin rights must not weaken employee least-privilege boundaries.
- Local-first operation must not be replaced by a cloud-only deployment.

---

### Task 1: Create repository documentation baseline

**Files:** README, AGENTS, SECURITY, CONTRIBUTING, project overview, approved baseline, quality form inventory, architecture overview, technology decisions, acceptance matrix and roadmap.

**Expected verification:** all required files exist; Markdown links resolve to repository paths or approved external URLs; no secret-like values or real data included.

### Task 2: Create contributor and GitHub collaboration templates

**Files:** `.github/PULL_REQUEST_TEMPLATE.md`, bug report and feature request issue templates.

**Expected verification:** templates ask for purpose, scope, tests, permissions/audit, data-integrity, offline impact and security impact without inviting credentials or production data.

### Task 3: Prepare local Git branch and publish-ready archive

**Expected verification:** repository is on `chore/repository-bootstrap`; no files are committed to `main`; zip archive contains the repository files but excludes `.git`, caches and secret files.

### Task 4: Publish to private GitHub after remote repository exists

**Prerequisite:** GitHub repository creation capability or the user creating a new empty private repository using GitHub's New repository page.

**Expected verification:** remote metadata confirms private visibility; default branch and protected-main policy are checked; files are pushed and fetched back for verification.

---

