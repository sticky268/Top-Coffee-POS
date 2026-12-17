# Commercial readiness tracker

## Payment accessibility and offline recovery | 16 December 2026

The separate Samsung cashier rehearsal passed against a fresh IntegrationFixtureSeeder database. Only the app API endpoint was made unreachable. The cached catalog supported checkout, the pending sale synced on reconnection, and SQLite confirmed one completed $3.50 order, one $5.00 cash tender with $1.50 change, and a $23.50 close from $20.00 opening cash with zero difference. The order had sync_status synced and a null created_offline_at. Do not infer original offline entry time from that field. Review reporting requirements before changing this contract because ShiftService treats a supplied offline timestamp differently. Signed upgrade and conflicting-data recovery remain outstanding.

Four new payment selector checks cover 320 × 800 at double text size in English and Khmer, with Coffee Studio light and dark. Flutter checked labeled controls, Android tap targets and text contrast. Analysis was clean. All 427 focused and 924 full-suite tests passed. A physical screen reader review remains open.

On Samsung, a fresh isolated debug app ran the offline socket probe across three cold launches. With the endpoint unavailable both sales stayed pending. The loopback server then recorded one request and dropped its response. Both sales remained pending. After restart, retrying the same payloads produced exactly two distinct receipts and two synced sales. The probe uses an on-device simulated server and a real local journal.

## Coffee Studio follow-up | 16 December 2026

Phase 3 checkpoint [a0d2a41](https://github.com/sticky268/Top-Coffee-POS/commit/a0d2a4143648905f86909b00137a8b7fd52f77fc) was verified against the remote branch. The entries below describe the subsequent implementation pass.

| Phase | Evidence | Remaining acceptance |
| --- | --- | --- |
| 4 | Responsive metric cards, shift and saved-order actions with distinct states. 421 focused tests and 918 total passed. | Review with target staff on shop equipment. |
| 5 | Common method choices, selected state, totals and localized split selectors for both ordering paths. 422 focused and 919 total passed. | Rehearse with the shop's enabled payment methods. |
| 6 | Activation badges on branch and staff records, tabular report values and localized comparison captions. 422 focused and 919 total passed. | Check representative populated reports with operators. |
| 7 | Khmer order filters, dates, period choices, counts and staff roles. Filter code and name preservation tested on a 320-pixel viewport at 200%. Analysis clean, 116 theme tests, 423 focused tests and 920 full-suite tests passed. Counts overlap. | Fluent Khmer review and screen reader checks. |
| 8 | Isolated Samsung debug app and disposable Laravel SQLite. One $3.50 cash sale, $5.00 tendered, $1.50 change and $23.50 close with zero difference. Native SQLite print recovery passed. Loopback TCP received 312126 bytes, 4300 raster rows, 180 bands and one final cut command. | No paper was printed. Test actual paper, drawer, tablet, desktop, signed upgrade and offline restart. |
| 9 | Backend in-memory SQLite suite ran 532 tests with 3171 assertions. 520 passed and 12 opt-in tests skipped. Windows check script parsed, Linux shell syntax passed. Rebuilt the stale private rehearsal package from committed source and verified 301 files. | The other Windows 11 PC, Linux deployment tests, MySQL 8 checks, trusted HTTPS, service recovery, off-site restore, production signing and supervised pilot remain open. |

The manager rehearsal now opens the Manager PIN tile in Settings. The Samsung test passed cancelled approval, incorrect PIN rejection, successful approval and duplicate replay. The API handled sale setup and closing. SQLite recorded one $3.50 refund, stock restored from 19.75 to 20 and zero closing differences on both synthetic shifts. The drawer attempt was unconfirmed. Flutter reported a teardown warning for a prior test ID. The final package list excluded both that ID and the temporary QA app. Restored the USB preview route and stopped the disposable server.

The working PC has no installed WSL environment. Do not treat the Windows package as a deployable server. The current QA pass did not deploy or use business data.

## Phase 3 | 16 December 2026

Separate reprint review removed generated COPY headings from direct and queued output. Existing job history, duplicate checks and unpaid bill warnings remain intact. Legacy prefixes are recognized for output cleanup and fingerprint compatibility only. Analysis clean, 218 focused tests and 918 total tests passed. Verify real paper on each printer before sign-off.

Coffee Studio remains the only interface. The local premium palette, typography, tokens, controls, forms, surfaces and shared badge were preserved. Reviewed the existing cashier startup await and Samsung evidence before checkpointing.

- 3.8C integrated badges into history, detail and successful checkout. The 153 focused tests and all 900 tests passed.
- 3.8D–E introduced floating, dismissible feedback with existing queue actions and tests for split records, legacy summaries, unknown states, large text and 4.5:1 minimum status text contrast. All 170 focused and 917 total tests passed.
- 3.9–3.10 added high-contrast borders, localized order dates and references, and checked Khmer order tiles at 320 and 1024 logical pixels in both appearances. Inspected 360-pixel Flutter renders with bundled fonts for English light and double-size Khmer dark. Analysis was clean and 917 tests passed. These checks cover widget rendering, not physical hardware.

Status as of 15 December 2026 — [Local commercial audit](AUDIT.md) complete. Hold live pilot and paid rollout pending the documented release checks. Earlier entries below are historical.

## Verified baseline
- GitHub access confirmed; repository default branch master.
- Local checkout: codex/manage-menu, HEAD 898c016 (merged PR 23).
- Existing local modifications preserved. Isolated source snapshot in C:/workspace/top-coffee-work.
- Git clone blocked by Windows MSYS named-object permission error. Snapshot has independent Git history; do not push this history to origin.
- Remote-tracking master is stale (e0e8b70); live master API routes differ from local HEAD. Reconcile before PR creation.

## Bugs and current work
- DISC-001: Saved Discounts renders Instance of NetworkException. Confirmed shared ApiException lacks toString; implemented message rendering in isolated snapshot. Automated verification pending.
- DISC-002: Connection failure underlying discount request remains unconfirmed. Local HEAD includes /menu/discounts and implementation; fetched master routes lack endpoint. Need verify live branch SHA, installed APK source, running backend and phone reverse forwarding.

## Ordered roadmap and acceptance gates
1. Baseline: reconcile master, branches, open PRs and Actions; inventory modules, migrations, tests and dependencies; reproduce discount request with safe diagnostics.
2. Financial integrity: totals, USD/KHR rounding, discounts, manager approvals, cash/QR confirmation, refund/void authorization, idempotency and inventory transactions; regression tests.
3. Security: tenant/branch isolation, role matrix, tokens, validation, audit atomicity, secrets and dependency audit; attack-path tests.
4. Reliability: offline durable queue, restart recovery, reconnect retries, duplicate prevention, session recovery and stock reconciliation; integration tests.
5. Business modules: audit auth, dashboard, orders/history, tables, menu/modifiers, inventory/recipes/movements, staff, shifts/cash, reports/analytics, branches and settings against business acceptance scenarios.
6. UI: consistent typography, compact responsive phone/tablet workflows, Khmer/English, accessible loading/empty/error states; widget and device checks.
7. Hardware: LAN/Bluetooth/USB receipts, Khmer rendering, drawer, retry recovery, original-looking reprints; real hardware acceptance required.
8. Release: HTTPS/environment hardening, safe migrations, encrypted backups and restore drill, monitoring, signed Android release, versioning, operations/user guides and release checklist.

## Test results
No tests claimed passed for this change yet. User-reported login/dashboard/menu/basic ordering are acceptance history, not fresh verification.

## Blockers and approvals
Physical phone, printer and cash drawer acceptance pending. Production deployment, paid services, destructive operations and real-data changes require approval. No business database changes performed.

## Workflow refinement
User verified Saved Discounts loads after backend startup and USB forwarding. Draft UI changes: compact phone cart footer with quantity badge and total on review action, tighter item cards, fixed summary footer above 460px height. Dart formatting passed; dependencies unresolved, widget/device verification pending. Not installed on phone.

## Baseline reconciliation update
PR 23 connector confirms base codex/manage-menu and merge SHA 898c0165d1db7cc2eb9204c34f9e2a32168ddc24. It was not merged into master. Recovered original history via local bundle and created codex/order-workflow-v2 at that merge; prior synthetic-history warning no longer applies to this branch. Master integration requires deliberate review of accumulated branch differences.

## Verification blocker
Direct Flutter invocation failed because C:/SDK/flutter/bin/cache/lockfile is outside permitted writable paths. No widget or regression pass claimed. Updated existing cart widget assertions for the clearer action label. Large-text phone footer retains stacked layout. Device installation pending.

## User-executed verification
flutter pub get succeeded. flutter analyze reported one info (relative lib import in new API message test); corrected to package import, analyzer rerun pending. Targeted API message and compact-cart tests passed: 8 tests. Phone acceptance pending. Pub get adjusted SDK-pinned dependencies and generated platform files; review separately before including.

Full user-run frontend suite: analyzer clean, 759 passed / 23 failed. Investigated stale review-action labels and missing compact cart key. Restored checkout-specific assertions, retained stable cart key, updated main-order presentation assertions. Rerun required; not declared passing.

Affected-suite rerun: 80 passed, 3 failed. Restored <600px scroll fallback after unreachable quantity control, honored explicit compact footer for short large-text screens, corrected remaining cart review assertion. Await rerun.

Latest user-run affected suite: all 83 tests passed, covering open-order payment, cashier layouts and checkout polish. Full-suite rerun and analysis after final changes pending. Android Gradle supports isolated POS_APPLICATION_ID; phone acceptance pending.

## Verified frontend checkpoint
User-run flutter analyze: no issues. Full flutter test: 782 passed. Debug APK build succeeded with API http://127.0.0.1:8000/api/v1 and isolated application ID com.example.top_coffee_pos.workflowtest. Build emitted Java native-access, share_plus Kotlin and Java 8 compatibility warnings; release/toolchain follow-up pending. Phone acceptance not yet performed. Backend and commercial readiness remain unverified.

## Resumed implementation
Inventory: 20 frontend feature directories, 113 Flutter test files, 60 Laravel test files. Isolated backend vendor dependencies absent; backend tests not run. Saved-discount picker now disables repeated taps through request and selection lifecycle and restores availability in finally; loading feedback added for Studio empty selection. Dart parse/format passed; analyzer/widget verification pending for this new change. Existing APK remains last verified build. Phone acceptance pending.

Saved-discount loading-guard verification: user-run analyzer clean and all 782 Flutter tests passed. New APK and phone verification pending.

Backend audit checkpoint: copied existing vendor dependencies into isolated checkout. composer validate succeeded with missing-license warning (license decision pending). Laravel test launch blocked because PHP reports bootstrap/cache non-writable under managed execution despite directory existing. No backend tests executed; SQLite memory environment selected, no business database changes. User-run backend verification needed.

Backend user-run suite completed: 516 warnings, 2 passed, 2974 assertions, 73.78 seconds; no failures shown. Not clean verification. Warning detail required. Isolated checkout has no .env (possible setup-related cause, not confirmed). Do not suppress warnings or mark backend complete.

Direct PHPUnit targeted MenuManagement test passed cleanly (1 test, 4 assertions). Original 516 warning count remains unexplained; distinguish Artisan runner from direct PHPUnit before changing application code.

Warning cause confirmed from diagnostic: phpdotenv file_get_contents missing isolated .env, repeated across suite. Created ignored test-only .env (SQLite memory, array session/cache, sync queue), no credentials or original config copied. Clean full rerun required.

## Clean backend checkpoint
User-run Laravel suite: 506 passed, 12 skipped, 2974 assertions in 15.82 seconds, no warnings. SQLite coverage verified; skipped opt-in MySQL/operational checks remain release gates. Frontend latest: clean analysis and 782 passed. Phone/hardware acceptance, MySQL concurrency, CI, dependency audit and production deployment remain pending.

Added tools/test-workflow-phone.ps1: validates device, checks frontend, builds isolated debug APK, forwards USB port, installs and launches test package. Restores Gradle override and working directory. PowerShell syntax parse passed; end-to-end execution pending user phone run. Does not start or change the business backend.

Premium ordering next increment: added shared DiscountOfferCard to Main and Open Order saved-offer pickers. Consistent selected indicator, prominent percent/USD amount and manager-approval text. Existing calculation callbacks retained. Added two widget cases for display and selection. Parse/format and diff check passed; analyzer/tests pending; not in installed APK. Prior phone workflow accepted by user.

Shared discount-card increment: user-run analyzer clean and 784 Flutter tests passed. Next presentation increment: Main Order uses existing responsive CheckoutTotalCard for consistent total emphasis and shows applied savings outside collapsed details. Financial calculations unchanged. Formatting passed; regression verification pending.

Total-card targeted suite: 48 passed / 3 failed, all Studio 200% text tests. Existing ensureVisible left detail-heading tap outside viewport after checkout scroll. Replaced with explicit upward scroll and hit-test reachability assertion; retains subtotal expansion and no-overflow assertions. Rerun required; no pass claimed.

Compact-cart focused rerun: 7 passed including large text. Open Order totals now reuse responsive CheckoutTotalCard/CheckoutAmountRow. Formatting passed; Open Order regression testing pending. Save-before-payment logic unchanged.

## Ordering presentation checkpoint
User-run latest flutter analyze: no issues. Full suite: 784 passed after shared discount cards, visible savings, Main Order total card and responsive Open Order totals. New phone build/visual acceptance pending. Previous phone workflow accepted, but not these latest visual changes. Backend prior checkpoint: 506 passed, 12 skipped, 2974 assertions. No production readiness claim.

## Inline discount redesign
Main Order and Open Orders now share inline branch offers, a USD field, active-only removal and a collapsed savings header. Studio keeps held-order actions separate. Offer identity participates in unsaved-change detection. Existing held-order revision and payment paths remain in place.

Flutter analysis clean. Full frontend run passed 785 tests. One additional test passed separately for branch retry, 12 offers at 200% text and custom cent validation. No backend or business data changes. Phone visual acceptance remains pending.

## Android workflow-test check
Installed and launched the isolated debug APK on the Samsung SM-N976N. Verified Main Order with three live presets, side-by-side USD field and Apply, selected check and collapsed savings. Friend 10% on $2.75 saved $0.28 and displayed $2.47. Checkout required scrolling or collapsing with the selected offer expanded. Removed the discount and temporary item and verified an empty $0.00 cart. No order saved or paid. Open Orders and custom entry still need on-device checks.

## Discount layout and device follow-up
Pinned totals and payment actions where height allows, retained accessible scrolling, improved dark selection contrast and preserved the custom field across keyboard resize. Samsung workflow-test verified Friend 10% on $2.75, replaced with $0.50 custom ($2.25 total), then restored Friend ($2.47). Checkout remained visible with the keyboard closed. Removed test item and discount. No live saves or payments.

Flutter analysis clean, 788 tests passed. SQLite in-memory MenuManagementTest passed 6 tests / 35 assertions including manager-only rejection and approval. Phone Held filter returned no matching orders, so held editing verified by widget tests only. Two earlier device orders reported expired subscription and need review. Neither retried nor removed.

## Pending hold review
Branch-scoped current catalog names appear on unsynced holds with ID fallbacks. Conflicting holds for one table show a warning and require confirmation before retry. The device check verified both baskets and their discounts in the isolated Samsung app. Neither request was submitted or removed. Confirmation cancellation verified by widget test. Flutter analysis clean and all 789 tests passed. The subscription screen now flags over-limit branch usage. No branch or plan changes in this follow-up.

## Isolated payment integrity checks
Reproduced a one-cent split-payment mismatch in Main Order. A $2.00 cash and $1.49 QR allocation enabled checkout on a $3.50 bill. The server correctly rejected an inexact split in isolated tests. New and held checkout now validate USD inputs as whole cents and reject fractional cents. Checked all 5,001 cent amounts from $0 through $50 and offered KHR note change at the configured 4,000 KHR/USD rate.

Flutter analysis clean, 791 tests passed. Backend SQLite in-memory suite had 510 passes, 12 opt-in MySQL skips and 3,010 assertions. Added tests for discounted cash underpayment, change, QR replay and method conflicts, and mixed cash/QR allocation and retry. QR is cashier-recorded only. No bank verification or MySQL concurrency claim. No device deployment, business database access or pending order replay in this check.

## Cashier QR confirmation
Both checkout screens now ask the cashier to check the merchant account before completing or printing a QR sale. Split payments show the QR portion only. Cancellation and changed amounts do not submit. No bank integration or automatic verification is implied.

Flutter analysis clean, 797 tests passed, including cancellation at 200% text on a small screen. Workflow-test APK installed on Samsung. Physical QR review remains pending because the device was locked. No live checkout, pending-order retry or payment performed.

## Samsung QR confirmation check
Verified both Complete Sale and Complete & Print on a temporary $2.75 Americano draft at T2. Both displayed the $2.75 merchant-account prompt. Go back canceled each action and the item remained in the cart. Removed the temporary item and returned to the dashboard, which showed zero orders and $0.00 sales today. No receipt printed or payment submitted. Both T1 requests were left untouched. Held and split QR flows have automated coverage only.

## Inventory and shift reconciliation
Isolated split-sale tests verified two recipe deductions, cost, cash change, QR exclusion from drawer cash, later-shift cash refund and restock using original quantities after a recipe change. Repeated sale and refund requests produced no duplicate effects. Fixed insufficient stock during sale deduction returning HTTP 500. The backend now returns 422 with the ingredient name so the device holds the request for review. Verified full rollback, held-order preservation and exact-stock retry after replenishment.

Flutter analysis clean, 798 tests passed. SQLite in-memory backend suite passed 513 tests with 3,061 assertions and 12 opt-in MySQL skips. No deployment, phone activity or business data changes in this step.

## Offline checkout recovery
Simulated a connection failure before acceptance and a lost response after acceptance with Dio. Reopened the outbox over the same in-memory store and verified automatic and manual sync together replayed the unchanged discounted cash request once, then confirmed the next sale. Further sync sent nothing. All 39 offline tests passed and analysis of the changed test was clean. Separately, 75 backend order and cafe operations tests passed on in-memory SQLite (567 assertions), including duplicate checkout protection. No live network interruption or physical device test.

## Samsung socket recovery
Ran integration_test/offline_socket_probe.dart as a separate debug APK (com.example.top_coffee_pos.offlineprobe, API_BASE_URL=http://127.0.0.1:1). Three launches with process stops between them used real Android encrypted SQLite journal entries and a loopback HTTP fixture. Connection refusal left two pending sales and zero receipts. Dropping the socket after recording one receipt left both pending. On restart the unchanged discounted payloads synced with receipt IDs 42 and 43 and two total fixture receipts. Analyzer clean. Removed the probe package. Port 8000 remained mapped. This checks the queue and transport, not cashier UI or live Laravel processing.

## Samsung cashier reconciliation against Laravel
Passed OFFLINE_PHASE=cashier in offline_sale_recovery_test.dart on Samsung using a separate cashierprobe APK and disposable IntegrationFixtureSeeder SQLite database at http://127.0.0.1:18294/api/v1. The test redirected only the app client to an unavailable loopback port, refreshed the cached catalog, queued a cash latte and used Sync now after restoring the connection. An additional sync left one completed order and one payment ($3.50, tendered $5, change $1.50). One 0.25 L deduction left 19.75 L and the second branch retained 20 L. The shift opened at $20 and closed at $23.50 expected and counted, difference zero, awaiting manager review. Updated integration finders to Review & checkout. Integration analysis clean. Only the cashier phase ran on device in this check. Temporary app and port mapping removed. Original 8000 mapping preserved.

## Samsung manager refund and stock restoration
Passed manager_approval_test.dart with TEST_MANAGER_RESTOCK=true in the separate managerprobe package against disposable Laravel SQLite on 127.0.0.1:18294. PIN enrollment requires a valid temporary APP_KEY in the server process. Verified rejected password and successful Settings enrollment, cancelled approval, wrong PIN rejection and correct PIN approval in the phone UI. The phone used the API to open the shift, create the sale, replay the approved refund and close the shift. Database inspection confirmed a single $3.50 restock refund, milk 20 to 19.75 to 20 litres and $20 expected and counted, zero difference. No physical drawer or payment provider tested. 32 focused backend tests passed, Flutter analysis clean. Temporary app, database, server and mapping removed. Original port 8000 preserved.

## Same-branch cashier and manager permissions
Samsung TEST_ROLES=true passed against disposable Laravel SQLite. Login and Daily Operations visibility were checked on screen. Authenticated API checks denied cashier access to staff, audit, sales reports, manager PIN status, stock adjustment, refunds and shift review (HTTP 403). Cashier stock viewing, sale and own shift close succeeded. The manager reviewed that shift. Switching back to cashier hid Owner report and audit access remained denied. Confirmed one $3.50 sale, zero refunds, one 0.25 L deduction and $23.50 counted with zero difference. Same-branch backend checks additionally verified a manager cannot close another operator's shift and can adjust stock. 53 focused backend tests passed (313 assertions), Flutter test file analysis clean. Flutter teardown referenced the prior managerprobe package. Explicitly removed roleprobe and verified both absent. Disposable server, mapping and database removed. No production role changes.

## Multi-branch isolation
Samsung TEST_BRANCHES=true passed with two managers in one disposable business. The test selected A, B, A and B via the branch provider, checked the Daily Operations branch label and queried orders, ingredients and sales reports through the authenticated app client. A had one $3.50 sale, 19.75 L remaining and $23.50 counted. B had one $7 sale, 19.50 L and $27 counted. Both shifts closed with zero difference. Switching from B to the A-only manager selected A automatically. Unfiltered net sales were $3.50. B order lists, stock, shifts and sales reports returned 403 and direct order lookup returned 404. Backend tests blocked cross-branch shift creation, checkout and stock adjustment without changing data. 97 focused tests passed with 739 assertions and Flutter analysis was clean. Removed branchprobe explicitly after Flutter targeted the prior package, verified both absent and removed the disposable server, database and mapping. Original port 8000 preserved.

## Daily sales, expenses and gross profit
In-memory Laravel test at 00:15 Phnom Penh time verified $7.00 gross sales less $0.50 discount and $1.00 consumed refund, leaving $5.50 net sales. The $1.32 ingredient cost remained, yielding $4.18 gross profit and 76% margin. Today's separate $1.25 expense excluded yesterday's $8.00. Subtracting today's expense gives $2.93 in this fixture. Refund and expense retries did not duplicate entries. Fixed the Flutter expense trend chart rounding amounts to whole dollars. Verified cents and tooltips at 320 logical pixels with 100% and 200% text. 101 backend tests (876 assertions), 75 Flutter tests and scoped analysis passed. Automated only, no device deployment or business data changes.

## Local encrypted recovery rehearsal
Fixed rejection of native hybrid age recipients. Nine Python tests passed with age 1.4.0 including damaged archives and wrong keys. Disposable MariaDB 10.4.32 on loopback, Laravel migrations and synthetic checkout data. Classic and hybrid encrypted backups each restored 54 tables and 192 rows in a fresh database with matching counts, data hash and two files. The hybrid restore command took 1.89 seconds on this small fixture. Verified $6.50 sale after $0.50 discount, $1 refund, 19.5 L stock and $25.50 shift close with zero difference. Source and populated restore targets were refused. Used encrypted_backup.py restore-rehearsal on Windows because restore_test.py enforces Unix mode 600. Removed temporary keys, binaries, archives and database instance. Production MySQL, scheduled jobs, off-site storage, owner keys and device-only pending orders remain outside this rehearsal.

## Local deployment and Android preparation
See [pilot preparation](../../deploy/PILOT.md). Generated an ignored preview ZIP with nine verified file digests, placeholder domain and ID, empty credentials and no activation approvals. Candidate generation requires a clean checkout and explicit hostname and application ID. Laravel readiness and Flutter production startup now reject the .invalid sample domain. Gradle rejects com.example release IDs. Four pack tests, one PHP test (26 assertions), four Flutter configuration tests and scoped analysis passed. Offline Android debug dry run succeeded and the missing signing configuration stopped the release dry run. Review the share_plus Kotlin plugin warning before upgrading Flutter. No real host, credentials, APK signing, deployment or business data changes. Linux service validation and signed device acceptance remain open.

### 15 December 2026 | UI and language audit

[Audit and follow-up](UI_LANGUAGE_AUDIT.md) and [screen inventory](UI_INVENTORY.md) cover 20 modules. Tested 40 offline route entries at two sizes, fixed four large-text overflows, improved Khmer fallback and corrected unavailable operations labels. Flutter analysis clean and 811 tests passed. Translation, native review, populated device checks and physical printing remain open. No deployment or business data changes.

### 15 December 2026 | English and Khmer device language

Added a persisted language selector to both designs, Flutter localization delegates and a first pass of Khmer UI copy including inline discounts, QR confirmation and duplicate sale warnings. Branch-specific bilingual receipt totals are opt-in. [Language audit](UI_LANGUAGE_AUDIT.md) lists open work. Flutter analysis clean, 816 tests passed including bilingual route checks at two sizes. Isolated debug APK built with the existing Kotlin migration warning. No installation, live data changes, deployment or printer use. Full translation, native wording review and physical printer checks remain open.

### Local security review | 15 December 2026

Laravel PHPUnit with in-memory SQLite, array cache and sessions completed 516 passing tests and 3,112 assertions. The 12 opt-in database engine, concurrency and migration checks require a disposable MySQL environment. Coverage includes session expiry and revocation, cashier and manager permissions, tenant and branch boundaries, and checkout and refund retries. Flutter passed 113 targeted tests across core/offline, features/auth and core/config. Composer locked audit reported no advisories. The tracked signing-file scan passed. Git ignores backend-skeleton/.env and frontend/android/key.properties.

Continue isolated staging preparation. Before live sales, run the database checks on MySQL 8 and Linux service checks on the release candidate. Verify runtime database grants, private network access, HTTPS, production secrets and signed Android key custody on the target systems. Rehearse encrypted recovery there. Reconcile the two T1 requests recorded in AUDIT.md before device migration.

### 15 December 2026 | Shop-day simulation

Added an isolated Laravel feature test covering cash, QR and split sales with a discount, repeated QR checkout, customer points, canceled dine-in hold and table release, partial cash refund replay, stock deduction, shift close and sales/profit reports. Expected closing cash was $28.25 with zero difference. Net sales were $19.50 and gross profit $15.54. The full in-memory SQLite backend suite passed: 529 tests, 3,144 assertions, 12 opt-in MySQL checks skipped. No business data was changed. Physical payment and printer behavior remain to be tested on target devices.

### Samsung preview | Cashier rehearsal

On the Samsung preview, signed in to disposable branch CI-01, opened a shift with $20.00, sold one CI Latte for $3.50, entered $5.00 tendered, and observed $1.50 change. Orders showed completed order CI-01-000001 once. Closed the shift at $23.50. A read-only query of the disposable SQLite database confirmed one completed cash payment, a closed shift, and a $0.00 difference. The seeded managers belong to a separate test business. Manager review of this shift and physical printer and drawer checks remain open.

### Samsung preview | Manager review

Added a disposable manager to CI Branch and reviewed closed shift #1 in Daily Operations on the Samsung. The app displayed Reviewed. A read-only SQLite check confirmed the reviewer and one shift.reviewed audit entry. Expected and counted cash both remained $23.50 with a $0.00 difference.

### 16 December 2026 | Samsung workflow regression

Ran the manager restock scenario against a separate local SQLite fixture. The phone UI rejected a wrong PIN and allowed cancellation without refunding. Correct approval and a replay produced one $3.50 refund and one approval audit entry. Stock returned from 19.75 to 20. The test used the API for shift opening, sale setup, replay and closing. Expected and counted cash were both $20.00.

Targeted backend checks passed 78 tests with 634 assertions. Ten opt-in MySQL checks were skipped. The hosted Windows installation and physical peripherals remain unverified.

The cashier test initially stopped before payment on an obsolete checkout label. Updated four integration tests to check the checkout screen and current Takeaway option. The cashier test now awaits app startup. On a fresh fixture the Samsung cashier rerun passed from sign-in to shift close. SQLite confirmed exactly one $3.50 cash sale, $5.00 tendered, $1.50 change, $20.00 opening cash and $23.50 expected and counted with zero difference. The earlier interrupted shift remains isolated in the first disposable fixture.

## Coffee Studio consolidation checkpoint

Date: 2026-12-16

### Completed

- Coffee Studio is the permanent application design.
- Removed Original design selection and legacy presentation branches.
- Removed obsolete dashboard layout preferences.
- Consolidated dashboard, navigation and cashier workspace.
- Consolidated shared components, products, categories and cart.
- Consolidated New Order and Open Order presentation.
- Consolidated menu management, inventory and order history.
- Consolidated Reports and Settings.
- Removed obsolete Coffee Studio design detection and theme marker.
- Retained AppTheme as the shared component styling foundation.
- Preserved light, dark and system appearance preferences.
- Preserved English and Khmer language selection.
- Preserved business data and existing operational workflows.

### Latest verified results

- Flutter analyze: no issues.
- Full Flutter regression suite: 812 tests passed.
- Studio layout tests: 9 passed.
- Appearance settings tests: 9 passed.
- Report tests: 74 passed.
- Open Order payment tests: 44 passed.
- Legacy design reference scan: zero matches.

### Checkpoint review

- Development branch: codex/order-workflow-v2.
- 203 intended files staged before tracker update.
- Staged whitespace validation passed.
- Preliminary secret-pattern scan found eight apparent false positives.
- Deployment preview ZIP excluded from Git.
- No production deployment or business database changes performed.

### Remaining work

- Complete local Git checkpoint and remote backup.
- Premium design system: colors, typography, spacing and components.
- Premium dashboard and cashier workspace.
- Premium ordering and checkout presentation.
- Management and reporting presentation improvements.
- Khmer translation and accessibility review.
- Verify receipt reprints follow the no-COPY-label requirement.
- Physical Android, tablet, desktop and printer acceptance.
- Complete outstanding commercial release gates.

The consolidation is verified by automated tests.
Physical device acceptance and production readiness remain pending.
