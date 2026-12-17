# Top Coffee POS commercial readiness | 15 December 2026

**Decision — hold paid launch and live pilot. Continue isolated staging.** The local build has passed the tested checkout, stock and access scenarios. A reproducible signed release, production-like infrastructure, field hardware and accountable recovery procedures still need evidence. The first proposed deployment is one supervised, cash-only Android shop. Wider rollout, iOS and bank verification are outside that scope.

## Evidence and limits

Reviewed the working tree on `codex/order-workflow-v2` based on `cadaf4fa408fd6055b12f3ca6a6bf668f7864a61`. This includes local edits and untracked files. The commit alone cannot reproduce the results. No current remote CI, customer installation or live host was verified. Older PR approvals in the project documentation belong to earlier builds.

| Check | Result | Interpretation |
|---|---|---|
| Flutter | 801 tests passed, full analysis clean, 14 workflow files passed read-only formatting | Local SDK and existing dependencies. Device acceptance is separate. |
| Laravel with in-memory SQLite | 516 passed, 12 skipped, 3,110 assertions | Includes business isolation, subscription enforcement, permissions, checkout, inventory, refunds and reporting. |
| Disposable MariaDB 10.4.32 | All 12 opt-in checks passed, 354 assertions | Nine concurrency cases, populated migration and two engine checks. The test harness now supports Windows and observes live InnoDB waits on MariaDB. MySQL 8 CI still required. |
| MariaDB reports | 48 passed, 563 assertions | Cross-engine rerun of existing report cases. Do not add these to the unique test count. |
| Dependency and signing checks | Composer locked audit returned no advisories. Tracked signing material scan passed. | No Android signing configuration in this workspace. These scans do not establish key custody, mobile dependency status or a signed artifact. |
| Deployment tests | Blocked on Windows by the Linux-only fcntl import | Rerun deploy/tests on Linux and verify the actual staged services. |

The [tracker](TRACKER.md) records earlier Samsung debug checks for discounts, QR cancellation, offline restart, cash reconciliation, manager refunds, account switching and branch isolation. Several steps used authenticated API calls or provider-driven navigation. The two pre-existing T1 requests were deliberately left untouched. Identify their owner and reconcile them before any device reset or migration. A server backup cannot recover sales that exist only on a device.

The earlier encrypted recovery drill restored 54 tables, 192 rows and two assets with both tested key formats. Its 1.89-second small-fixture result is unsuitable as a customer recovery commitment. A daily schedule can lose up to a day of synced changes even when successful. See [backup and recovery](../backup-and-recovery.md).

## Prioritized release decisions

| Order | Responsible role | Evidence needed before accepting live payments |
|---|---|---|
| 1. Freeze the candidate | Engineering | Review the branch against the intended base, including generated files and lockfiles. Include new inline discount controls and hold summary with their callers and tests. Verify removal of the two superseded discount widgets. Rebuild from a clean checkout and attach the commit, CI logs and artifact hashes. |
| 2. Validate staging | Engineering and operations | Run the [validation workflow](../../.github/workflows/pos-validation.yml) on the exact candidate, including Linux deployment tests, MySQL 8 races, runtime grants and encrypted restore. Verify HTTPS, public directory boundaries, private database access, persistent cache, migration and rollback. Capture successful production, tenancy, business settings and operations health checks on staging. |
| 3. Reconcile pilot settings | Owner and operator | Onboarding and checkout-controls default to 10%. The [pilot check](../../backend-skeleton/app/Console/Commands/BusinessSettingsCheck.php) requires 0%. Follow the corrected [launch procedure](../five-business-launch.md) for every active pilot business. Require shifts, manager controls, enrolled managers and cash-only configuration. Confirm permissions after sign-in. QR and card entries are cashier-recorded. |
| 4. Prove continuity | Operations and recovery deputy | Verify off-site retention, two independent key copies, matching application key, daily schedule, backup failure and freshness alerts, HTTPS and login alerts. Restore on another host, reconcile sales and files, and time recovery through successful checkout. Rehearse failed deployment rollback and retained offline queues. |
| 5. Accept the signed device | Engineering and shop operator | Verify permanent package ID, certificate, production HTTPS endpoint, install and upgrade over retained test data. Test lost-device revocation, locked screen, offline conflict recovery and restart on target hardware. Record English and Khmer receipt legibility, widths, totals, feed, cut, reconnect, reprint, queue recovery and drawer behavior. The printer was unavailable. |
| 6. Authorize one shop | Business owner | Agree pricing, trial conversion and renewal, support contact, incident coverage, privacy and retention, accounting exports and recovery targets. Confirm staff training and opening balances. Record acceptance using the [pre-pilot checklist](../pre-pilot-checklist.md). |

The handoff requests original-looking reprints. The older checklist calls for COPY. Confirm which behavior the owner accepts and record how staff distinguish reprints in the print history before hardware sign-off. No printer behavior was changed by this audit.

## Pilot exit criteria

After the gates above, run one supervised shop for at least one full operating week. Each day reconcile sales less discounts and refunds, cash movements, counted cash, stock usage, expenses, unresolved sync requests, print history and backup freshness. Record reviewer and variance resolution. Gross profit excludes operating expenses.

Pause the pilot for duplicate transactions, cross-business access, unexplained financial or stock differences, lost pending orders or failed recovery. Preserve evidence and reconcile before resuming. Expand one business at a time only after reviewed closes, a successful separate-host restore and owner approval. Use a separate business record for each independent customer.
