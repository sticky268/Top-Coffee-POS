# Top Coffee POS terminal handoff

## Current checkpoint | 16 December 2026

Use Coffee Studio only. Keep light, dark and system appearance, the existing login, English and Khmer, both order paths and inline discounts. The older discount instructions below are historical. Never stage the Windows check ZIP or change live data.

Phase 3 through 3.10 has local Flutter evidence. Shared status badges now cover order history, order details and checkout success. Payment summaries distinguish split records before deduplicating display labels. Individual payment amounts remain in their existing rows. Status contrast, large text, high contrast and floating feedback have regression coverage. Physical hardware and rollout remain separate gates in TRACKER.md and AUDIT.md.

Continue the user's authorized full commercial-readiness mission, beginning with the inline discount redesign below. Read docs/commercial-readiness/TRACKER.md and inspect live git status before editing.

## Workspace and history
- Work here: C:/workspace/top-coffee-work. Flutter frontend/, Laravel backend-skeleton/.
- Branch: codex/order-workflow-v2; original Git history recovered via bundle.
- Repository: https://github.com/sticky268/Top-Coffee-POS (default master).
- IMPORTANT: PR 23 merged into codex/manage-menu, NOT master. Current branch descends from merge 898c016. Do not merge into master without reviewing accumulated differences.
- Changes are locally committed; no push/PR/merge has been verified in this session.
- Preserve uncommitted analysis_options, pubspec.lock and generated platform files created by user-run Flutter tooling. Review separately; never discard blindly.
- Original app/backend checkout: C:/Users/lokle/Projects/top-coffee-pos/top-coffee-pos-premium-pr23. Preserve its changes and business data.

## Verified state
- Latest full Flutter analysis clean; 784 tests passed after responsive Main/Open totals and shared discount cards.
- Laravel: 506 passed, 12 skipped, 2974 assertions. Skips: opt-in MySQL concurrency/migration/engine tests (still release gates).
- Isolated backend .env is ignored and intentionally testing/SQLite :memory:. Do not run this as the business server.
- Phone test app previously built/installed and basic cart workflow accepted. Latest card/total changes still require phone visual acceptance.
- Phone: R3CM90KZQCM. Test ID com.example.top_coffee_pos.workflowtest; API http://127.0.0.1:8000/api/v1 through adb reverse. Original backend must remain running on port 8000.
- tools/test-workflow-phone.ps1 checks, builds, installs, launches test app. In Windows PowerShell: powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/test-workflow-phone.ps1.
- Work Mode could not write SDK cache or let PHP recognize cache permissions; user ran tests. CLI should assess its own permissions rather than assume this persists.

## Next requested change: compact inline discounts
User dislikes current discount section and accepted recommendation:
- SAME component/workflow for Main Order and Open Orders.
- One collapsed header: No discount, or selected offer and savings.
- Header expands inline in order summary; no saved-offer bottom sheet or nested discount sections.
- Small preset tiles: name and percentage/USD amount, selected green border/check.
- USD custom amount field beside Apply (responsive stacking only when required for accessibility).
- Remove control only when active.
- Selecting preset replaces custom; custom replaces preset; preserve manager approval, branch scope and server validation.
- Preserve integer-cent calculation and save-before-payment, selected menu_discount_id and held-order revision behavior.
- Do not promise zero scrolling for arbitrarily many offers/large text; keep controls accessible.

Relevant files:
frontend/lib/features/pos/presentation/widgets/cart_panel.dart
frontend/lib/features/pos/presentation/widgets/menu_discount_button.dart
frontend/lib/features/pos/presentation/widgets/open_order_discount_controls.dart
frontend/lib/features/pos/presentation/widgets/discount_offer_card.dart
frontend/lib/features/pos/presentation/open_order_screen.dart
frontend/lib/features/pos/application/cart_controller.dart
frontend/test/features/pos/compact_cart_test.dart
frontend/test/features/pos/open_order_payment_test.dart
frontend/test/presentation/checkout_polish_test.dart

## Broader approved scope
Complete premium consistent UI, essential POS modules, auth/permissions, orders/tables, cash/QR/discount/refund integrity, inventory/recipes, shifts/cash, reports/branches/settings, offline durable sync/idempotency, security, printing and release docs. Botanical palette forest green/ivory/espresso/copper. English/Khmer and USD/KHR. Reprints resemble originals without COPY/REPRINT. Tracker contains roadmap.

Routine reversible edits, branches, tests, commits, pushes, PRs and verified routine merges authorized. No destructive Git, force push, real data deletion, paid services or production deployment without approval. Never expose/commit secrets. Do not claim hardware/physical acceptance or commercial readiness from unit tests. Continue independent work instead of repeatedly asking permission. No subagents unless user requests delegation.
