# Top Coffee POS: eight-phase acceptance record

The original plan is retained here so later chats do not substitute a different roadmap. A passing automated suite is evidence of the covered behavior, not proof of an untested production environment or physical device.

## Current GitHub candidate status — 29 November 2026

- `master`: `08157f7858af8f121e15fab80be00bb70824660c`.
- PR [#18](https://github.com/sticky268/Top-Coffee-POS/pull/18) is open and draft: `codex/reports-time-cashier` at `86515bac7697bbe7c53d62bded772081bfa35a6a`, based on current `master`.
- PR [#19](https://github.com/sticky268/Top-Coffee-POS/pull/19) is open and draft: `codex/manage-menu` at `9162d6b5decd831f1c9007614812f8176ae42c27`, based on PR #18. The three commits after application candidate `21a8a36` update only these two release-status documents. Preserve both branches and complete PR #18 acceptance before reviewing PR #19 as the next layer.
- PRs #11, #12 and #13 are merged. PR #14 is still open; its base commit is 33 commits behind current `master`, so refresh/review it before considering merge.
- All 8 reported checks for the exact PR #18 head passed on 20 October 2026. All 9 reported checks for PR #19 application candidate `21a8a36` passed on 28 October 2026. The 9 checks for current documentation-updated PR #19 head `9162d6b` were in progress when this record was refreshed. These results do not certify device, hardware, hosting or production acceptance.

The historical phase evidence below remains tied to its named test runs and candidate; do not promote it to current release acceptance without repeating the required checks.

| Phase | Delivered behavior | Automated evidence | Remaining acceptance |
| --- | --- | --- | --- |
| 1. Core POS and Orders | Checkout; dine-in/takeaway; tables; cash/card/QR/split payment records; bill/receipt actions; held-order editing/cancellation; same-paid-total completed-order adjustments | OrderTest, CancelHeldOrderTest, OrderListingTest, TableBranchIsolationTest, OrderNumberBranchIsolationTest; checkout/open-order Flutter tests | Card/QR are recorded methods, not an integrated payment gateway. Confirm any chosen payment terminal/provider separately. |
| 2. Kitchen Management | Entire Kitchen Display feature intentionally removed at the owner's request | Fresh/populated kitchen cleanup regression tests in OrderTest; existing orders/payments/stock remain unchanged | Do not restore KDS or require kitchen acceptance. Rehearse cleanup on a production database copy. |
| 3. Inventory and Products | Ingredients, products/variants/photos, recipes, automatic sale deductions, low-stock status, wastage reasons/negative-stock guard, movement history, purchasing | IngredientManagementTest, RecipeManagementTest, ProductManagementTest, PurchaseTest, OrderTest; Recipe Editor cancellation widget test | Verify actual ingredient units, recipes and opening balances before launch. |
| 4. Staff, Customers and Branches | Roles/permissions, staff, customers, loyalty, branch management and isolation | UserTest, CustomerTest, LoyaltyTest, BranchTest, TableBranchIsolationTest; auth/branch/customer Flutter tests | Verify the intended staff-role assignments with the business owner. |
| 5. Reports and Business Management | Date-filtered reports, sales/payment/order-type totals, top products, dashboard, expenses, suppliers/purchases, audit logs, subscriptions | ReportsTest, ExpenseTest, SupplierTest, PurchaseTest, AuditLogTest, AuditLogApiTest, SubscriptionTest, SubscriptionEnforcementTest | Reconcile opening business data and sample real-world reports. |
| 6. Printing and Offline Reliability | Durable order outbox and exact UUID replay; cashier/branch/server isolation; bounded offline catalog/session cache; visible pending/review/confirmed states; server price guard; printer acknowledgement/failure handling | Unit/widget coverage and pending checkout backend tests pass. Native Android-emulator printer acceptance on the physical XP-N160II passed, with paper output confirmed by the owner. Native SQLite/protected-session save and force-stop recovery passed with an isolated simulated API. | Confirm any different physical cashier device, live API reconnection under load, and the actual configured logo/layout before launch. Uncertain/rejected orders require human reconciliation. |
| 7. Professional UI/UX | Existing coffee theme, shared controls, light/dark layouts; clear pending orders and cached catalog notice; stale branch catalog response guard | Design-system/navigation/widget tests, catalog race tests and pending-order layout tests | Final real-device accessibility and usability walkthrough. |
| 8. Production Readiness | Full CI, read-only production check, release URL guard, Android internet permission, private release signing and application-ID requirements, deployment/backup/recovery runbook | 302 backend tests / 1,313 assertions; 235 Flutter tests; clean analysis; Android debug build and GitHub CI passed. Laptop MySQL backup/restore compared all 49 tables / 986 rows and passed staging migrations, with source data unchanged. | Production hosting is deferred by the owner. Actual server HTTPS/configuration, private signing/application ID, target-device acceptance, business configuration and approval remain release requirements. PRs #11–#13 are merged. PR #18 and PR #19 remain open drafts; complete their current acceptance gates before any merge. PR #14 is open but its base is 33 commits behind current master and must be refreshed before review. |

## Offline operating rules

- Successful API acknowledgement produces a server-confirmed order. Connection/time-out/5xx failures leave a durable local request, with the original UUID and exact payload.
- Pending orders are not included in confirmed sales reports and cannot print a paid receipt. The cashier must not collect a second payment merely because confirmation is delayed.
- Reconnection automatically retries pending requests while the signed-in app is open. Opening/resuming the application and selecting a branch restricts processing to that cashier and branch. Other users' requests remain stored until the original cashier signs in.
- The Pending Orders screen provides manual sync and explicit retry of rejected requests. Validation, price, permission, subscription and UUID conflicts remain for review; they are not silently overwritten or deleted.
- Offline catalog snapshots expire after 24 hours. Offline session restoration uses a device-protected snapshot no older than 8 hours, bound to the current token. New login and privileged management changes require the server. Server authorization is rechecked for every replay.
- Prices, stock, table availability and business permissions remain server-authoritative. A changed total blocks a new sale before stock/payment writes. An already accepted UUID returns the original sale without charging again, even if prices subsequently change.
- Offline data is isolated by API server, user and branch. The legacy Drift cache tables are retained for compatibility, but the outbox uses its own durable SQLite journal.
- If local persistence fails, checkout fails before sending a new request. Do not delete app data, uninstall, or reset the device while pending orders exist.
- Automatic retry is foreground app recovery, not a claim of background synchronization while the operating system has stopped the app. Reopening restores the saved queue.

## Evidence and release decision

The laptop acceptance batch uses code candidate `f04947266a72b374a7d9fd6338045cefe6170cb5`. The original checkout was updated successfully, preserving the generated-file snapshot in Git stash. Printer acceptance used an Android Pixel Tablet emulator connected to a physical network XP-N160II; offline acceptance used native Android persistence with a simulated transport and no real sales. The MySQL staging rehearsal retained the backup and isolated staging copy. Private credentials and database contents are not included in Git.

The initial integration harness omitted Flutter's `--no-uninstall` flag and reset emulator-local app data between runs. It was corrected, and the subsequent save/recovery run passed both phases and normal-app restoration. Backend sales were not altered by the fixture tests. Future native acceptance runs must preserve app data or use a separately identified test installation.

## Business review follow-up

The follow-up backend suite passed 311 tests / 1,355 assertions. Regression coverage now checks completed-payment report breakdowns, dashboard branch order numbers/split payments, archived-branch sales history, business isolation for administrators and branch-scoped models, nested product availability selectors, corrupt staff assignments, and inactive-account token reuse. Existing test fixtures explicitly associate staff with their branch's business.

A read-only audit of the retained laptop MySQL staging copy completed. Report/dashboard totals matched independent queries; stock ledgers and staff/order branch consistency checks passed. Four historical orders require payment reconciliation, and two legacy kitchen-only staff accounts require an owner policy decision. The audit did not rewrite sales, payments, stock, roles or working data. Detailed business records are retained locally rather than committed to the repository. These findings remain launch acceptance items.

Store test output and migration/printer rehearsal records with the release. Update this table with actual results rather than marking all phases complete from implementation alone. Production credentials, signing keys, permission to merge/deploy, and physical-device results are separate release requirements.
