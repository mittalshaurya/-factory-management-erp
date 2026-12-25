# Quality Management — Module Design and Handover

**Status:** Quality module implemented independently on `feature/quality-management`; source form inventory and operating rules are approved, and the additive Quality V2 schema plus `QUALITY_INSPECTOR` role mapping are approved for this branch. The migration has not been applied to any local or production database.
**Project:** Factory Management Software / Factory ERP
**Requirements source:** Notion — Factory Management Software — Requirements & Decisions (latest relevant sections dated 2026-12-13 and 2026-12-14)
**Repository baseline:** `feature/employee-user-management-java` at the time this module branch was created
**Module boundary:** Quality owns its reports, inspections, special-attention follow-up, instrument register and calibration records. It does not own Job Cards, production events, warehouse stock or dispatch allocation.

## 1. Goal

Digitise the factory's existing Quality records without replacing the paper/Excel forms with one universal checklist. Every Quality form remains a distinct form type, with its own header fields, parameters, source specifications, test methods, observations and print layout.

Reports must be stored and retrievable by report date and Job Card/reference. The signed-in Quality Inspector is the report recorder; server identity and timestamp are authoritative. The digital report must preserve the physical form's information and support a printout faithful to the source layout.

## 2. Included form types

1. **Board Line Inspection Report**
   - Header: Date, Job Card No., Inspector Name, Time, Shift (source form pre-labelled DAY), Batch No., Job Name.
   - Parameters: C/B flute temperature; pre-heater 1 and 2 temperatures; hot-plate temperature; boiler pressure at boiler and fluting; board size; reel size; cutting size; flap size; C/B flute; board thickness; moisture; paper combination; pasting defects; viscosity; sheet weight; GSM; BS.
   - Source examples retained verbatim: `95° C ± 10`, `75° C ± 10`, `80° C ± 10`, `120° C ± 10`, `9 KG`, `7 KG`, `8% (±2)`, and `VISUAL` where printed.
   - Five independent observation slots per applicable parameter.

2. **Jali Inspection Report**
   - Header: Date, Job Card No., Shift, Time, Inspector Name, Job Name.
   - Parameters: required length, width and height; Jali thickness; board moisture; Jali weight; Jali BS; paper combination; proper creasing; delamination; bubbles; line out; board cutting; artwork.
   - Preserve source wording and methods, including `±3 mm`, `±1`, `AS PER STD.`, `AS PER REQ.`, measuring tape, gauge meter, moisture meter, weight machine, BS machine and visual inspection.
   - Five independent observation slots per applicable parameter.

3. **Printing & Folder Gluer Inspection Report**
   - Header: Date, Job Card No., Shift, Time, Inspector Name, Batch No., Job Name.
   - Parameters: required length/width/height; printing thickness; board moisture; box weight; box BS; box colour; colour batch number; colour viscosity; glue viscosity; proper creasing; delamination; bubbles; line out; board cutting; artwork; miss print.
   - Preserve source methods and specification text. The printed serial number repeats; internal field codes must be unique.
   - Five independent observation slots per applicable parameter.

4. **Folder Gluer Inspection Report**
   - One logical form represented in Sheet2 of both the Jali and Printing workbooks, pending confirmation of any real process difference.
   - Preserve six separate dimension fields: required and observed length, required and observed width, required and observed height.
   - Retain other source parameters, methods, specifications, remarks and five observation slots.

5. **Glue Inspection Report**
   - Header/attribution: Date, Prepared By, Auth. By. `Auth. By` is an attribution field, not a routine approval gate.
   - Time-series columns: Starch, CASTIC (source spelling), BOREX (source spelling), Water, Time, Tank Viscosity, JEL POINT (source spelling), Tank Temperature, Corrugation Viscosity, Panel Temperature, Item Name, Production.
   - Preserve the source's hourly rows from 9–10 AM through 8–9 PM.
   - Units are missing in the workbook for some values. Do not invent units or silently normalise suspected spellings.

6. **Instrument Calibration Register**
   - Fields: instrument name, manufacturer, instrument location, certificate number, calibration date, due date, review date and reviewer.
   - Each physical instrument receives a unique system identity even when names repeat.
   - The uploaded workbook contains historical sample dates. Never treat them as current calibration status without checking the live physical register/certificates.

## 3. Approved Quality workflow and business rules

### Routine reports
- The Quality Inspector creates and submits the report.
- Reports are automatically visible to Admin on the system dashboard.
- Routine reports do not require an in-charge approval and do not generate an immediate alert.
- Printed Incharge Signature placeholders remain form content only; they do not create a digital approval gate.
- Reports remain searchable by date and Job Card/reference.

### Five observations and special attention
- One bundle contains 25 boxes. Inspection reporting is job-level, not one report per box.
- The existing production inspection approach records five observations at different points in the job. Exact observation timing/interval and the full sampling frequency are not yet specified; do not invent them.
- Preserve five individual values for each applicable inspection parameter. An average may be calculated and displayed, but it must never hide an individual out-of-tolerance observation.
- If any observation fails its applicable tolerance, mark the job/report for special attention. Do not infer tolerances where the form says `AS PER STD.`, `AS PER REQ.` or `AS PER SPECS`.
- The inspector performs the secondary inspection, records the secondary report and makes the operational decision. Keep this decision distinct from the original report.
- Admin reviews the inspector's decision before final disposition for flagged cases. Admin retains ultimate system-wide authority to overrule; record the original decision, review, override reason, actor, time and resulting state.
- A flagged case records its reason, secondary-inspection details, current follow-up status and final disposition. The monthly follow-up must be able to count flagged jobs that passed after secondary inspection, failed, and remained unattended, with their reasons.
- Identify the affected production quantity/range through traceability. If it cannot be reliably identified, hold the full Job Card as the safe default until a disposition is recorded.
- Prevent ordinary release of the affected quantity to finished stock until disposition is recorded. The eventual stock-release link will be connected in the final integration work.
- The exact critical/minor severity matrix and numerical thresholds must be supplied/approved; do not invent them.

### Instrument calibration
- Show the instrument and its recorded calibration status where relevant to an inspection.
- The rule for blocking use of an overdue instrument is not approved yet. Do not automatically block an inspection solely because a stored due date has passed until the calibration rule is approved and current instrument data are verified.

## 4. Separation and integration contract

This module is being developed independently because other chats are assigned Stock/Warehouse, Employee, and Sales.

Quality owns:
- Quality form definitions/catalogue and source-faithful labels.
- Quality report records and their observation values.
- Glue Inspection time-series entries.
- Instrument and calibration records.
- Special-attention cases, secondary inspection records, Admin review/override evidence and monthly flagged-case outcomes.

Integration points to defer to the final integration chat:
- Job Card identity is now validated through the Production-owned read-only lookup port when submitting the four job-level Quality reports. Keep the scalar Job Card reference; no cross-module foreign key is introduced. Production batch/quantity/range references and final Quality clearance remain separate integration work.
- Employee/Account identity for Inspector, reviewer and Admin. Use the authenticated principal in API operations; do not create another employee/account model.
- Finished-stock release hold/disposition event. Quality determines the hold/disposition; Warehouse/Stock owns inventory movement and release posting.
- Dashboard/report aggregation outside the Quality module.

## 5. Implemented API surface (Quality branch)

- `GET /api/quality/forms` — list the eight source-faithful form definitions.
- `POST /api/quality/reports` — submit one of the four job-level inspection forms with five independent observations per parameter.
- `GET /api/quality/reports?reportDate=&status=&jobCardReference=` — report history and daily filtering.
- `GET /api/quality/reports/{id}` — retrieve a report and its observations.
- `GET /api/quality/special-attention?status=` — queue and case history for Quality reporting and Admin review permissions.
- `GET /api/quality/special-attention/monthly?year=&month=` — monthly totals using the factory's Asia/Kolkata business calendar.
- `GET /api/quality/special-attention/{caseId}/secondary-inspections/latest` — retrieve the latest secondary inspection.
- `POST /api/quality/special-attention/{caseId}/secondary-inspections` — record the secondary inspection and recommendation.
- `POST /api/quality/special-attention/{caseId}/admin-reviews` — accept, override, return for review, or manually mark unattended with a required reason.
- `GET/POST /api/quality/glue-inspections` and `GET /api/quality/glue-inspections/{id}` — separate twelve-row Glue Inspection history.
- `GET/POST /api/quality/instruments` and `GET/POST /api/quality/instruments/{id}/calibrations` — instrument register and calibration history.

All routes have server-side permission checks. Quality report observations may include optional actual sample timestamps; no sampling interval is prescribed. Admin ACCEPT actions must agree with the secondary Inspector recommendation. Conflicting decisions require an explicit OVERRIDE action. MARK_UNATTENDED is a manual Admin action with a reason; no automatic elapsed-time threshold is invented.

## 6. PostgreSQL persistence schema — approved for branch implementation

Shaurya approved creation of a dedicated Quality V2 migration on 2026-12-21. The migration is additive and is confined to `feature/quality-management`; it has not been applied to any local or production database.

Migration: `apps/api/src/main/resources/db/migration/V2__quality_management.sql`.

It creates nine tables:
- `quality_reports` — job-level report header, external Job Card reference, Inspector account attribution and report state.
- `quality_observations` — separate observation slots 1–5 for each parameter; text and numeric observations are both supported, with source specification/method snapshots.
- `glue_inspection_reports` and `glue_inspection_entries` — separate time-series form and up to 12 source rows; units remain unspecified.
- `quality_instruments` and `instrument_calibrations` — stable instrument identity and historical certificate/date records.
- `quality_special_attention_cases` — one traceable case per flagged job-level report, including affected quantity reference, follow-up state and final reason.
- `quality_secondary_inspections` — Inspector's secondary report and recommendation.
- `quality_admin_reviews` — separate Admin review/override record with actor, reason, previous and resulting states.

Four Quality permissions are inserted: `quality:read`, `quality:report`, `quality:special-attention:review`, and `quality:instruments:manage`. All four are assigned to ADMIN. The dedicated `QUALITY_INSPECTOR` role receives only `quality:read` and `quality:report`; ordinary EMPLOYEE accounts receive no Quality permissions. This role mapping was explicitly approved on 2026-12-21.

No foreign keys are created to unfinished Job Card, Production, Warehouse, Stock or Sales modules. The existing V1 Employee migration is unchanged. Flyway remains disabled by default for local environments, and the user's local database has not been accessed.

## 7. Permissions and audit proposal

Quality permission codes added by V2:
- `quality:read`
- `quality:report`
- `quality:special-attention:review`
- `quality:instruments:manage`

The backend enforces permissions for every route. V2 grants all four Quality permissions to ADMIN and grants only `quality:read` plus `quality:report` to `QUALITY_INSPECTOR`. Ordinary EMPLOYEE accounts receive no Quality permissions. The dedicated role mapping was approved on 2026-12-21. Admin has system-wide access and override authority. Routine report submission is not gated by a second approver. Special-attention decisions and overrides are written to dedicated review history and the central audit log with actor, timestamp, affected record, reason and before/after state. An Admin ACCEPT action must agree with the secondary inspector recommendation; a conflicting decision must use the explicit OVERRIDE action and provide a reason. When affected quantity is unknown, the case API reports hold scope as WHOLE_JOB_CARD; a known quantity is reported as AFFECTED_QUANTITY. Warehouse enforcement remains deferred to final module integration.

## 8. Verification plan

- Unit tests: all six form types are present and distinct; parameter codes are unique; source labels/specifications are preserved; five-sample layouts remain on the correct forms; Glue and Calibration keep their own structures; Folder Gluer dimensions remain separate.
- API integration tests cover Admin report submission/retrieval, five observations, optional sample timestamps, failed-observation flagging, non-Quality account denial, duplicate observation slots, rejection of Glue forms from the job-report endpoint, secondary inspection, explicit Admin override, manual unattended disposition, whole-Job-Card hold when affected quantity is unknown, IST month boundaries, twelve-row Glue history, instrument registration and invalid calibration dates.
- PostgreSQL migration tests run only against a disposable PostgreSQL 19 CI database. Do not apply the module migration to the user's local database.
- Flutter CI analyzes and tests the client POC and builds Android/Windows debug targets. The Quality page remains a standalone module screen until final navigation integration.
- PDI, Incoming Kraft Paper, Job Card Quality reports and Glue Inspection now have in-memory PDF generation and Print report actions from saved history details. The printouts reproduce saved API values, including PDI checklist/defect rows and variable kraft reel rows. Automated PDF-generation tests cover the four report families plus the instrument calibration register; widget coverage checks PDI, Incoming Kraft and instrument print entry points. Physical print-layout comparison against the supplied source forms is still pending; the current PDF labels are English-only until an embeddable Devanagari font is added, so Hindi print fidelity is not yet complete.
- No real factory calibration list, tolerances, units, shift lists or production quantity records are to be fabricated for tests.

## 9. Open factory inputs (not blockers for catalogue work)

1. Exact five-observation timing/interval during the job.
2. Effective job-specific tolerance source and critical/minor severity matrix.
3. Glue Inspection units and confirmation of CASTIC, BOREX and JEL POINT terminology.
4. Whether additional shifts exist beyond the pre-labelled DAY source templates.
5. Current physical instrument list and calibration certificates.
6. Whether overdue calibration blocks a given inspection.
7. Exact print paper size/printer profile and the physical sign-off meaning, if any, of obsolete signature placeholders.

## 10. Current branch status

- Branch: `feature/quality-management`, based on the Employee/User backend baseline.
- Cross-cutting correction workflow: Quality source forms and Job Card reports currently have no module-local edit/resubmission endpoint. The approved one-hour own-record correction window and post-window Admin approval/unlock policy must be supplied by the shared record-correction capability during final integration. Do not duplicate correction-request tables or implement a Quality-only interpretation; preserve Quality's record ownership, audit trail and field-level scope when integrating that shared capability.
 No module merge or cross-module integration has been performed. Parallel module branches may have colliding V2/V3 migration numbers; reconcile them into one sequence during final integration rather than merging migrations blindly.
- Source-faithful immutable catalogue and unit tests cover eight source form types under `apps/api/src/main/java/com/factoryerp/quality/catalog/` and `apps/api/src/test/java/com/factoryerp/quality/catalog/`.
- Additive V2 migration: `apps/api/src/main/resources/db/migration/V2__quality_management.sql`. It creates nine Quality tables and four Quality permissions; V1 remains unchanged.
- Report API: secured form catalogue, job-level report submission/retrieval/history with date and Job Card filters, five independent observations per parameter, manual inspector PASS/FAIL/NOT_ASSESSED/N/A recording, source-form remarks persisted in the existing `header_data` JSONB column, audit events and failed-observation special-attention case creation.
- Special attention: Admin queue, secondary inspection records, Admin accept/override/return-for-review/unattended history, explicit override for decisions that conflict with the inspector recommendation, manual Admin marking of unattended cases (no automatic time threshold), monthly counts for open, secondary-recorded, passed, failed and unattended cases, and a derived hold scope (whole Job Card when affected quantity is unknown). Warehouse enforcement remains a final integration task.
- Glue Inspection: separate 12-row hourly report API; it is not forced into the five-observation job-report structure.
- PDI and Incoming Kraft Paper: additive V3 tables and secured submit/list/detail APIs with source-date filters under `/api/quality/source-forms`; the PDI integration fixture exercises nested source-row counts under the Critical/Major/Minor headings; PDI stores box checks, vehicle checks and individual defect-row counts grouped by severity; the form catalogue lists the same 14 printed Critical/Major/Minor defect rows individually; Incoming Kraft Paper stores variable reel rows and the printed summary fields. The catalogue explicitly distinguishes repeating reel rows from time-series forms. The Flutter report-history tab exposes Job Card and date filters. These forms do not use the five-observation Job Card endpoint.
- The Flutter Quality screen now exposes separate PDI and Incoming Kraft Paper tabs, and saved PDI/Kraft history records can be printed as generated PDF copies from their detail dialogs. PDI captures the printed production date and dispatch date, plus the box/truck checklist and source-row counts grouped under the printed Critical/Major/Minor headings, including Transit Scuffing (rather than one aggregate per severity); history filters by dispatch date and no separate inspection-date field is exposed. Incoming Kraft Paper uses the received date printed on its source form for entry and history filtering; the database's shared `report_date` column is populated from these source dates rather than shown as an extra field. The first Critical defect row is kept marked as source wording unclear because the scan wording is not fully legible; legacy aggregate-count payloads remain accepted; incoming kraft supports variable reel rows, received-date entry and date-filtered full reel-level report history. The PDI API validates exact source checklist keys and PASS/FAIL/NOT_ASSESSED statuses, validates row-level defect counts as whole non-negative numbers, and prevents dispatch dates before production dates. The source-form service history query was changed to a single joined read rather than per-report reel queries. Integration coverage includes submit/retrieve/list, Inspector access, ordinary Employee denial, duplicate reel-row rejection, required source-date validation and PDI validation. Widget coverage opens both source-form entry screens, verifies Hindi PDI and Incoming Kraft Paper labels, checks phone-sized dialog layouts and rejects an empty reel submission before calling the API.
- Calibration: instrument register, calibration certificate history, due/review dates and reviewer username attribution resolved from the existing user account. The instrument expansion panel can print the calibration register and certificate history. No overdue-calibration blocking rule is implemented.
- Flutter POC: standalone Quality module screen at `poc/flutter-client/lib/screens/quality_management_pages.dart`, with report, special-attention, instrument, Glue, PDI and Incoming Kraft Paper tabs. API methods are in `poc/flutter-client/lib/api/erp_api_client.dart`. It is deliberately not wired into `HomePage`; cross-module navigation remains for the separate final integration chat.
- Quality CI: `.github/workflows/quality-module-ci.yml` runs Java 25/Maven against disposable PostgreSQL 19, only on API/workflow changes (plus pull requests), and supports manual `workflow_dispatch` so Flutter-only and documentation-only commits do not launch redundant API tests. Run #149 exposed two test assertion mismatches (Admin review returns HTTP 201; Inspectors may read the special-attention queue but cannot perform Admin review). These assertions were corrected. Latest run #50771764535 completed successfully on commit `8d2c25c2c7277db8297f5a74b574f8c946658f3c`, including PostgreSQL container startup and the full Maven test step.
- Flutter CI includes `feature/quality-management`, supports manual `workflow_dispatch`, and remains path-filtered to Flutter source/workflow changes; an earlier Android/Windows POC run passed analysis, tests and debug builds, while the latest UI changes are awaiting a runner.
- `QUALITY_INSPECTOR` role mapping is approved and implemented: read/report only. Admin retains review/override and instrument-management permissions.
- No migration has been applied to the user's local database. Flyway remains disabled by default. No production deployment has occurred.



- Latest verification note (2026-12-23): Quality run #322 and Flutter POC run #235 both failed before any job step ran; GitHub reports `runner_id: 0` and empty `steps`. Manual retry attempt #2 of API run #318 and Flutter run #229 also failed at runner allocation, and no job logs were created. The workflows use standard GitHub-hosted `ubuntu-latest` and `windows-latest` labels; no repository-level runner configuration fault is evident. GitHub's public status page reports Actions operational and no incident on 2026-12-22, so the remaining cause is likely repository/account-specific hosted-runner availability or usage policy, but the exact account restriction is not visible through this connection. This is not a source/test failure. The API workflow filters out Flutter-only and documentation-only changes and supports manual dispatch; the Flutter workflow also supports manual dispatch. This reduces unnecessary CI load but does not resolve runner provisioning. Latest PDI source-row handling (with the illegible Critical label explicitly marked unclear), inspector attribution in both source-form views/history, reel-row boundary validation, text search combined with dispatch/received-date filters, responsive search controls, readable history detail and Hindi localization for both PDI and Incoming Kraft Paper remain unverified until runners execute the jobs.

## 10. Additional supplied Quality templates — source recovery status

The project history identified three additional factory templates, and on 2026-12-22 the user supplied images of two of them directly in this conversation:

- **Hindi Pre-Dispatch Inspection (PDI) Report** — image source inspected. Header fields include customer name, product name, production date, dispatch date, invoice number and truck number. The quality-check section has a box checklist and a truck checklist. The production defect section has Critical, Major and Minor columns, each with a count. Printed box-check labels include damaged boxes, mixed/dirty boxes, bird-dropping contamination and wet boxes (the exact Hindi wording should be retained from the source image in the eventual print template). Truck checks include box height, tarpaulin condition and rope length. The PDI checker signature is present. Unclear handwriting is sample data, not a field definition.
- **Quality Report of Incoming Kraft Paper** — image source inspected. Header: Mill Name, Invoice/Packing Slip, Recvd. Date, Mentioned GSM and Mentioned BF. Variable reel rows: Reel No., Size (Inch), Weight (K.G.), Actual GSM and Actual B.F. Summary fields: Average GSM, Cobb, R.C.T. and Ash Percentage, with signatures. The sample image's handwritten values are not factory acceptance criteria and must not be seeded as defaults.
- **Finished Carton Inspection Report** — identified in prior project context as an actual supplied template, but its original file/image has not yet been recovered in this conversation. Do not invent its exact fields or layout.

On 2026-12-22 the user explicitly approved an additive Quality schema extension for the PDI and Incoming Kraft Paper forms. Implementation is on the Quality branch as migration `V3__additional_quality_source_forms.sql`, with dedicated PDI header/checklist/defect-count storage and incoming-kraft report/reel-row storage. The V2 schema and other modules remain unchanged. The new API uses existing Quality permissions: Inspector may submit; Quality readers may retrieve. PDI is a Quality inspection record; Dispatch remains responsible for shipment execution. Incoming Kraft Paper inspection is Quality-owned, while Purchases owns supplier/PO/receipt records and Warehouse owns accepted/held stock quantities and movements. Finished Carton inspection remains Quality-owned; Warehouse owns finished-stock receipt, location and balance.

The latest accessible uploaded workbooks additionally confirm that the Jali workbook contains a separate **Folder Gluer Inspection Report** on Sheet2. It remains a distinct form type. The duplicate Gum Viscosity Format uploads contain the same Glue Inspection sheet structure and should not create duplicate form types.

- Latest Flutter verification attempt (2026-12-23): run #246 was created for the final PDF and history-action changes, but both Android and Windows jobs failed before any step ran; both job step lists are empty and no logs are available. The current environment also has no local Flutter/Dart executable, so these changes are committed but not yet compile/test verified. Do not interpret the runner failure as a source-level test failure.

- Latest calibration-attribution verification (2026-12-23): API run #325 and Flutter run #253 both failed before any step executed; their job step lists are empty and no logs are available. The API test now asserts the reviewer username on calibration history retrieval, and Flutter PDF/widget tests cover the printed reviewer attribution. These changes remain unverified by CI because hosted runners were not allocated.


## 11. CI provider — CircleCI

- Primary CI for the Quality branch is CircleCI, configured in `.circleci/config.yml`.
- The `quality-api` job uses Java 25/Maven and a disposable PostgreSQL 19 service, then runs `mvn --batch-mode --no-transfer-progress -f apps/api/pom.xml clean test`. Surefire test results are retained as CircleCI test results and artifacts.
- The `flutter-android` job installs Flutter 3.50.3, generates the disposable client project, runs dependency resolution, analysis and widget/POC tests, then builds an Android debug APK and stores it as an artifact.
- Both jobs are filtered to `feature/quality-management`. No blanket retries are configured.
- The former GitHub Actions Quality and Flutter workflows remain available only through manual `workflow_dispatch`; they no longer run automatically on pushes/PRs.
- CircleCI project activation and first pipeline execution have not yet been verified from this environment. The CircleCI integration/CLI is not connected here, and no CircleCI token is available. Do not report a CircleCI run as successful until the project is connected and the first pipeline completes.
- Windows desktop build is not yet included in the CircleCI pipeline; the Android build and shared Flutter tests run in CircleCI. Retain the manual GitHub workflow only as a fallback while CircleCI project activation is completed; do not mistake it for primary CI.


## Production Job Card reference integration — 2026-12-25

The consolidated `integration/full-erp` branch now validates Quality job-level report references against the authoritative Production Job Card registry.

- The Quality report endpoint calls the `ProductionJobCardLookup` port by exact Job Card number before writing a report.
- A missing Job Card is rejected; a valid reference is canonicalised to the Production Job Card number in the report and audit event.
- Production owns Job Card persistence. Quality remains owner of report and observation records.
- No new table, migration or cross-module foreign key was added.
- This does not create a final Quality clearance or define which forms are mandatory for a job. Those remain gated by the approved workflow and inspection rules.
- Tests were added but not run; no build or migration was run.
