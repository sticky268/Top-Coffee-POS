# UI source inventory | 15 December 2026

Scan of handwritten Dart under frontend/lib. Each row links a public Screen class to its source file. Text counts cover literal English candidates passed to Text and common tooltip, label, hint and helper fields in that file. Shared files can appear more than once. A test reference means the class name appears in a test source. It does not prove that the entire screen was exercised.

| Area | Screen | File text candidates | Test reference |
|---|---|---:|---|
| core / offline | [PendingOrdersScreen](../../frontend/lib/core/offline/pending_orders_screen.dart) | 19 | yes |
| core / printer | [CashDrawerActivityScreen](../../frontend/lib/core/printer/cash_drawer_activity_screen.dart) | 7 | yes |
| core / printer | [PrintQueueScreen](../../frontend/lib/core/printer/print_queue_screen.dart) | 14 | yes |
| audit_log | [AuditLogScreen](../../frontend/lib/features/audit_log/presentation/audit_log_screen.dart) | 6 | none found |
| auth | [LoginScreen](../../frontend/lib/features/auth/presentation/login_screen.dart) | 9 | yes |
| branches | [AddBranchScreen](../../frontend/lib/features/branches/presentation/add_branch_screen.dart) | 14 | none found |
| branches | [BranchesScreen](../../frontend/lib/features/branches/presentation/branches_screen.dart) | 11 | none found |
| branches | [EditBranchScreen](../../frontend/lib/features/branches/presentation/edit_branch_screen.dart) | 18 | none found |
| customers | [AddCustomerScreen](../../frontend/lib/features/customers/presentation/add_customer_screen.dart) | 13 | none found |
| customers | [CustomerDetailScreen](../../frontend/lib/features/customers/presentation/customer_detail_screen.dart) | 24 | none found |
| customers | [CustomersScreen](../../frontend/lib/features/customers/presentation/customers_screen.dart) | 4 | none found |
| customers | [EditCustomerScreen](../../frontend/lib/features/customers/presentation/edit_customer_screen.dart) | 7 | none found |
| dashboard | [DashboardScreen](../../frontend/lib/features/dashboard/presentation/dashboard_screen.dart) | 5 | yes |
| expenses | [AddExpenseScreen](../../frontend/lib/features/expenses/presentation/add_expense_screen.dart) | 10 | none found |
| expenses | [ExpensesScreen](../../frontend/lib/features/expenses/presentation/expenses_screen.dart) | 26 | none found |
| home | [HomeScreen](../../frontend/lib/features/home/presentation/home_screen.dart) | 5 | none found |
| inventory | [AddIngredientScreen](../../frontend/lib/features/inventory/presentation/add_ingredient_screen.dart) | 13 | none found |
| inventory | [EditIngredientScreen](../../frontend/lib/features/inventory/presentation/edit_ingredient_screen.dart) | 15 | none found |
| inventory | [InventoryMovementHistoryScreen](../../frontend/lib/features/inventory/presentation/inventory_movement_history_screen.dart) | 14 | yes |
| inventory | [InventoryScreen](../../frontend/lib/features/inventory/presentation/inventory_screen.dart) | 36 | none found |
| loyalty | [LoyaltySettingsScreen](../../frontend/lib/features/loyalty/presentation/loyalty_settings_screen.dart) | 19 | none found |
| menu | [ManageMenuScreen](../../frontend/lib/features/menu/presentation/manage_menu_screen.dart) | 15 | yes |
| menu | [MenuSectionScreen](../../frontend/lib/features/menu/presentation/manage_menu_screen.dart) | 15 | yes |
| menu | [MenuEditorScreen](../../frontend/lib/features/menu/presentation/menu_editor_screen.dart) | 20 | yes |
| operations | [OperationsScreen](../../frontend/lib/features/operations/presentation/operations_screen.dart) | 33 | yes |
| operations | [PaymentOperationsScreen](../../frontend/lib/features/operations/presentation/payment_operations_screen.dart) | 9 | none found |
| orders | [EditOrderScreen](../../frontend/lib/features/orders/presentation/edit_order_screen.dart) | 14 | none found |
| orders | [OrderDetailScreen](../../frontend/lib/features/orders/presentation/order_detail_screen.dart) | 20 | yes |
| orders | [OrdersScreen](../../frontend/lib/features/orders/presentation/orders_screen.dart) | 17 | yes |
| pos | [CheckoutScreen](../../frontend/lib/features/pos/presentation/checkout_screen.dart) | 55 | yes |
| pos | [HeldOrderCheckoutScreen](../../frontend/lib/features/pos/presentation/held_order_checkout_screen.dart) | 10 | none found |
| pos | [OpenOrderScreen](../../frontend/lib/features/pos/presentation/open_order_screen.dart) | 40 | yes |
| pos | [PosScreen](../../frontend/lib/features/pos/presentation/pos_screen.dart) | 10 | yes |
| pos | [SelectTableScreen](../../frontend/lib/features/pos/presentation/select_table_screen.dart) | 11 | yes |
| pos | [TableManagementScreen](../../frontend/lib/features/pos/presentation/table_management_screen.dart) | 68 | none found |
| products | [CategoryManagementScreen](../../frontend/lib/features/products/presentation/category_management_screen.dart) | 22 | none found |
| products | [ProductFormScreen](../../frontend/lib/features/products/presentation/product_form_screen.dart) | 17 | yes |
| products | [ProductsScreen](../../frontend/lib/features/products/presentation/products_screen.dart) | 8 | none found |
| products | [RecipeEditorScreen](../../frontend/lib/features/products/presentation/recipe_editor_screen.dart) | 13 | yes |
| purchasing | [PurchaseCreationScreen](../../frontend/lib/features/purchasing/presentation/purchase_creation_screen.dart) | 25 | none found |
| purchasing | [PurchaseHistoryScreen](../../frontend/lib/features/purchasing/presentation/purchase_history_screen.dart) | 9 | none found |
| purchasing | [SuppliersScreen](../../frontend/lib/features/purchasing/presentation/suppliers_screen.dart) | 23 | none found |
| reports | [ActivityReportScreen](../../frontend/lib/features/reports/presentation/activity_report_screen.dart) | 14 | yes |
| reports | [BranchComparisonScreen](../../frontend/lib/features/reports/presentation/branch_comparison_screen.dart) | 9 | yes |
| reports | [InventoryReportScreen](../../frontend/lib/features/reports/presentation/inventory_report_screen.dart) | 21 | yes |
| reports | [InventorySourcesScreen](../../frontend/lib/features/reports/presentation/inventory_report_screen.dart) | 21 | yes |
| reports | [ProfitReportScreen](../../frontend/lib/features/reports/presentation/profit_report_screen.dart) | 15 | yes |
| reports | [ProfitSourceItemsScreen](../../frontend/lib/features/reports/presentation/profit_report_screen.dart) | 15 | none found |
| reports | [ReportsHomeScreen](../../frontend/lib/features/reports/presentation/reports_home_screen.dart) | 8 | yes |
| reports | [ReportWorkspaceScreen](../../frontend/lib/features/reports/presentation/reports_home_screen.dart) | 8 | yes |
| reports | [ReportsScreen](../../frontend/lib/features/reports/presentation/reports_screen.dart) | 26 | yes |
| reports | [SalesHistoryScreen](../../frontend/lib/features/reports/presentation/sales_history_screen.dart) | 12 | yes |
| reports | [SalesReportDetailsScreen](../../frontend/lib/features/reports/presentation/sales_report_details_screen.dart) | 8 | none found |
| reports | [ShiftReportsScreen](../../frontend/lib/features/reports/presentation/shift_reports_screen.dart) | 5 | yes |
| reports | [TrendsScreen](../../frontend/lib/features/reports/presentation/trends_screen.dart) | 6 | yes |
| settings | [AboutScreen](../../frontend/lib/features/settings/presentation/about_screen.dart) | 6 | none found |
| settings | [ReceiptSettingsScreen](../../frontend/lib/features/settings/presentation/receipt_settings_screen.dart) | 67 | yes |
| settings | [SettingsScreen](../../frontend/lib/features/settings/presentation/settings_screen.dart) | 6 | yes |
| splash | [SplashScreen](../../frontend/lib/features/splash/presentation/splash_screen.dart) | 0 | none found |
| staff | [AddStaffScreen](../../frontend/lib/features/staff/presentation/add_staff_screen.dart) | 18 | none found |
| staff | [EditStaffScreen](../../frontend/lib/features/staff/presentation/edit_staff_screen.dart) | 19 | none found |
| staff | [StaffDetailScreen](../../frontend/lib/features/staff/presentation/staff_detail_screen.dart) | 4 | none found |
| staff | [StaffScreen](../../frontend/lib/features/staff/presentation/staff_screen.dart) | 18 | none found |
| subscription | [SubscriptionScreen](../../frontend/lib/features/subscription/presentation/subscription_screen.dart) | 9 | none found |

## Error copy review

These are possible direct error strings in Text widgets. Review the error type and user-facing wording at each site. Some typed exceptions already provide a friendly message.

- [print_queue_screen.dart line 46](../../frontend/lib/core/printer/print_queue_screen.dart#L46)
- [print_queue_screen.dart line 192](../../frontend/lib/core/printer/print_queue_screen.dart#L192)
- [expenses_screen.dart line 360](../../frontend/lib/features/expenses/presentation/expenses_screen.dart#L360)
- [inventory_movement_history_screen.dart line 107](../../frontend/lib/features/inventory/presentation/inventory_movement_history_screen.dart#L107)
- [loyalty_settings_screen.dart line 173](../../frontend/lib/features/loyalty/presentation/loyalty_settings_screen.dart#L173)
- [operations_screen.dart line 657](../../frontend/lib/features/operations/presentation/operations_screen.dart#L657)
- [table_management_screen.dart line 271](../../frontend/lib/features/pos/presentation/table_management_screen.dart#L271)
- [inline_discount_controls.dart line 78](../../frontend/lib/features/pos/presentation/widgets/inline_discount_controls.dart#L78)
- [purchase_creation_screen.dart line 155](../../frontend/lib/features/purchasing/presentation/purchase_creation_screen.dart#L155)
- [purchase_creation_screen.dart line 215](../../frontend/lib/features/purchasing/presentation/purchase_creation_screen.dart#L215)
- [reports_home_screen.dart line 366](../../frontend/lib/features/reports/presentation/reports_home_screen.dart#L366)
- [reports_screen.dart line 46](../../frontend/lib/features/reports/presentation/reports_screen.dart#L46)
- [receipt_settings_screen.dart line 582](../../frontend/lib/features/settings/presentation/receipt_settings_screen.dart#L582)
- [receipt_settings_screen.dart line 633](../../frontend/lib/features/settings/presentation/receipt_settings_screen.dart#L633)
- [receipt_settings_screen.dart line 690](../../frontend/lib/features/settings/presentation/receipt_settings_screen.dart#L690)
- [receipt_settings_screen.dart line 737](../../frontend/lib/features/settings/presentation/receipt_settings_screen.dart#L737)
