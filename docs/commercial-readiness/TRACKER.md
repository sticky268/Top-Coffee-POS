# Commercial readiness tracker

Status: audit in progress; production readiness NOT established. No completion percentage until a verified inventory and acceptance denominator exist.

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
