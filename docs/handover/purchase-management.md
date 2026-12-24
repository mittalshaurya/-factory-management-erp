# Purchases Management — Handover

**Updated:** 2026-12-22  
**Branch:** feature/purchase-management-java  
**Current branch head at this handover:** d813c238f480c6e1fc2cdaaeb7a85500763b0fed  
**Repository:** mittalshaurya/-factory-management-erp

## Independence boundary

Purchases has reached the point where its own supplier, purchase-order and goods-receipt work can continue without the unfinished Sales, Employee, Quality, Warehouse, Maintenance or Production department modules.

It uses only common ERP foundations:
- Authentication, user identity, permissions and the shared audit service.
- Master Data items and units of measure, including item/unit conversion validation.

It does not call another operational department's API to create or maintain its own records. The later Warehouse inward, Quality inspection/acceptance and any other cross-department handoffs remain separate integration contracts. Those integrations are not prerequisites for continuing independent Purchases development.

## Implemented backend

- Supplier create, list, detail and update APIs; supplier codes are normalised and case-insensitively unique; suppliers can be active or inactive.
- purchases:read and purchases:write permissions are enforced server-side. The migration grants them to ADMIN only; department-role grants remain unapproved.
- Purchase-order creation, list and detail APIs with generated PO numbers and multi-line orders.
- Supported line categories: STANDARD_GOODS and PAPER_OR_OTHER_DIRECT_COST.
- Optional Item Master linkage; active item and configured unit conversion are validated. Active UOM is required.
- Goods receipt create, list and detail APIs with generated receipt numbers, multiple lines, partial receipts and cumulative received/outstanding quantities.
- Over-receipt is retained as entered and reported with a negative outstanding quantity and an explicit flag.
- Date validation rejects an expected delivery date before the PO date and a receipt date before the PO date.
- Duplicate PO-line entries within one receipt and lines from a different PO are rejected.
- Supplier, PO and receipt write operations are audited.
- Additive V3/V4 migrations. Flyway remains opt-in for normal local application startup.

## Implemented client POC

The disposable Flutter Windows/Android client POC now has a permission-gated Purchases area:
- Supplier listing, create/edit and active/inactive status.
- PO creation with multiple lines, both supported line categories, optional Item Master selection and UOM selection.
- PO detail view with ordered, received, outstanding and over-received quantities.
- Goods-receipt creation against a PO with multiple receipt lines, receipt date and supplier document reference.
- Goods-receipt history and detail view.
- English/Hindi labels and Purchases navigation.
- Client visibility uses purchases:read / purchases:write; the API remains authoritative for access control and validation.

This is a development POC, not a production installer or a deployed client. It uses the existing secured API; client devices do not connect directly to PostgreSQL.

## Strict ownership boundaries

- Purchases records the supplier delivery and the quantities stated as received. It does not update Warehouse stock balances, post inventory movements, reserve locations or issue stock.
- Warehouse remains the owner of physical inward posting, stock ledger and location balances. A future handoff must be idempotent/once-only and agreed during integration.
- Purchases does not decide Quality acceptance, rejection, rework or hold states. Those decisions remain with the Quality workflow.
- Purchases does not depend on Production, Sales or Maintenance records to create its own POs or receipts.
- Do not add purchasing rates, discounts, GST, freight apportionment, supplier bills, payment or accounting workflows without the required factory decision. These remain outside the approved initial scope.

## Verification

### Backend

- Verified full Java 25 / PostgreSQL 19 API CI run [#22](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011218476) on commit 7fcc698eed70abc8aa32110b3a6936708a778261: **33 tests passed, 0 failures, 0 errors**, including **15 Purchases integration tests**.
- Purchases integration coverage includes supplier access/create/duplicate handling, role denial, inactive suppliers and units, item/UOM conversion validation, both PO line categories, PO and receipt date validation, partial receipts, over-receipt visibility, wrong-PO-line rejection and duplicate PO-line rejection.
- The earlier shared API-suite bootstrap failure was fixed in the disposable Employee integration-test fixture by applying Flyway in BeforeAll before fixture cleanup. This is test setup only; it does not change Employee runtime behaviour.
- Latest branch-head API workflow [#26](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011867325) was still running when this handover was prepared. Recheck it before claiming the latest branch head is fully green.

### Flutter client

- The Flutter CI workflow now includes feature/purchase-management-java.
- A previous analyzer failure exposed an incorrect receipt-draft removal expression; the correction is in commit ea57036fb3a07d93176d3e8a4f57b28d59d2287b.
- The Master Data widget tests now use a fake API instead of attempting real loopback HTTP requests under TestWidgetsFlutterBinding.
- Purchases model tests and page-navigation/permission widget tests have been added.
- Latest branch-head Flutter workflow [#112](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51011867304) was still running when this handover was prepared. Android and Windows analysis, tests and debug builds must be confirmed before treating the client POC as verified.

## Remaining decisions and later integration

1. Supplier legal/mandatory fields and supporting documents.
2. Whether rates, payment terms, discounts or freight need to be added, and their rules.
3. Who may create, approve, issue and amend purchase orders.
4. Final receipt inspection/acceptance stages and the Quality handoff.
5. Short delivery and over-receipt disposition.
6. Purchases department role grants and CEO/management visibility.
7. Cost-centre requirements for direct-cost purchase lines.
8. Exact once-only integration contract with Warehouse inward.

Do not invent these rules. Keep them as proposals/open decisions until the factory confirms them.

## Database and release safety

- No V3/V4 migration has been applied to the user's local or production database.
- No production deployment, merge to main or merge with another feature branch has been performed.
- Parallel branches can have colliding Flyway version numbers; reconcile the migration sequence during final ERP integration rather than merging migration files blindly.
- Keep this work on the Purchases feature branch until the shared integration stage.

## Main repository references

- Design: docs/modules/purchase-management-design.md
- Detailed spec: docs/superpowers/specs/2026-12-21-purchase-management-design.md
- Implementation plan: docs/superpowers/plans/2026-12-21-purchase-management.md
- Flutter POC notes: poc/flutter-client/README.md


## Latest verification correction — 2026-12-22

This section supersedes the earlier in-progress notes above.

- Verified code/test head: `decc85007905d94c44b9c5a0cbe658f7914084bf`.
- Latest Java API CI [run #28](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51012343376) completed successfully: 33 total API tests passed, including 15 Purchases integration tests; zero failures and zero errors.
- Latest Flutter client CI [run #113](https://github.com/mittalshaurya/-factory-management-erp/actions/runs/51012343068): Android analysis and the full widget/POC test suite passed. At the time of this update, Android debug APK build was still in progress; Windows analysis passed and the Windows widget/POC tests were still in progress. Do not claim the Android APK or Windows debug build passed until the workflow reports success.
- The Master Data Hindi widget test now mirrors the production locale wiring with an AnimatedBuilder and MaterialApp locale property. This is a test harness correction, not a business logic change.
