# UI and language audit | 16 December 2026

The app now offers English and Khmer under Settings → Language in both designs. English is the default. The device remembers the selection across sessions and applies it to all staff. Khmer coverage remains partial. A bilingual pilot still needs a fluent review of the wording and physical receipt tests.

## Language implementation

The [catalog](../../frontend/lib/core/l10n/catalog.dart) includes navigation, common actions, inline discounts, payment choices, duplicate payment warnings and QR confirmation. Only translate interface copy. Keep names, identifiers, API values, money and permissions unchanged. Untranslated strings fall back to English.

Receipt Settings → Payment → English and Khmer receipt totals is a separate per-branch option, off by default. It adds bilingual totals and payment labels to new receipt jobs. Existing queued jobs keep their original captions. The setting leaves item names, merchant text and receipt column headings unchanged. Verify wrapping on paper at each supported width.

The [language test](../../frontend/test/presentation/language_test.dart) checks a fresh provider scope after switching languages and validates message placeholders. The route sweep now runs in both languages. The inventory below predates these changes.

## Coverage

The [source inventory](UI_INVENTORY.md) covers 20 feature modules and shared screens. It identifies 64 public screen classes, including nested and legacy views. Of these, 33 had no direct class reference in test files. Navigation tests can still exercise those screens indirectly. Literal counts are review hints and exclude some dynamic messages.

The [route test](../../frontend/test/presentation/route_layout_test.dart) exercised 40 of 47 route declarations with simulated network failures, an admin session and an in-memory store. It checked dark Coffee Studio at 360 × 800 with 200% text and Original at 1024 × 800 with normal text. Home layout redirected to Settings as expected. Retrying table management loaded five mixed-language sample names.

The sweep excluded `/`, `/login`, `/pos/checkout`, `/customers/:id/edit`, `/products/form`, `/inventory/edit` and `/inventory/history`. Separate previews covered login and checkout. Offline entry checks do not establish that every populated, role-specific or editing state fits.

## Fixed and verified

- Applied the bundled Khmer font as a fallback for text and buttons. Checked the riel symbol in checkout previews. The [product test](../../frontend/test/presentation/khmer_layout_test.dart) covers both designs, light and dark, at 360 × 800 and 800 × 1024 with 200% text.
- Allowed dashboard errors, table filters, table cards and receipt preview headings to grow or wrap. Compact table management keeps refresh and add actions available.
- Made room for the Appearance heading in Studio settings. Missing cash difference and discount figures now say “Unavailable”. Costing warnings remain specific to costing.
- Expanded Khmer coverage across the dashboard, Daily Operations, ordering, menu and stock management, reports, staff, settings and printer recovery. Standardized “Sales Reports” and added English singular and plural checks for counts alongside Khmer labels.
- Flutter analysis found no issues. All 821 Flutter tests passed, including the English and Khmer offline route sweep. Populated records, server messages and some date formats may still show English.

## Follow-up by workflow

| Modules | Next acceptance check |
|---|---|
| Splash, auth, home, dashboard, branches | Check startup and role redirects, long branch names and access to home actions at large text. The narrow dashboard clipped a branch name and the Studio hero pushed actions below the fold. |
| POS, orders, menu, products | Test long modifiers, discount approvals, payment, change, cancellation and reprint with realistic bilingual data. Confirm amounts stay visible. |
| Customers, loyalty | Check edit validation, search and points messages with Khmer names and long values. |
| Inventory, purchasing, expenses | Exercise edit and history forms, quantities, supplier names, failed saves and retries. |
| Operations, reports, audit log | Remove repeated headings and check dates, currency, missing values and translated event descriptions. |
| Settings, staff, subscription | Check permission denials, subscription states, language persistence and receipt preferences after restart. |
| Shared navigation, offline queue, printing | Review pending and failed states with TalkBack. Confirm retry instructions and physical Khmer receipt output on shop equipment. |

## Localization sequence

1. Finish untranslated checkout, approvals, offline recovery and shift close states. Follow with reports, settings, inventory, product and staff forms. Test populated states as well as failures.
2. Review the [possible raw exception messages](UI_INVENTORY.md#error-copy-review) and map known failures to actionable local messages. Keep technical details in diagnostics.
3. Have a fluent Khmer reviewer check payment terminology, plurals, dates and USD/KHR formatting. Run both languages with populated screens on signed builds and target hardware before bilingual rollout.
