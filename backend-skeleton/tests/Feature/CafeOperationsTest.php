<?php

namespace Tests\Feature;

use App\Models\{Branch, Business, User, Order, Payment, Ingredient, Unit, Product, Category, OrderItem, RecipeItem, ProductVariant};
use App\Services\{StockMovementService, SaleInventoryService};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Spatie\Permission\Models\Permission;
use Tests\TestCase;

class CafeOperationsTest extends TestCase
{
    use RefreshDatabase;
    private User $actor;
    private Branch $branch;

    protected function setUp(): void
    {
        parent::setUp();
        $business = Business::factory()->create();
        $this->branch = Branch::create(['business_id' => $business->id, 'name' => 'Cafe', 'code' => 'OP-01', 'timezone' => 'Asia/Phnom_Penh']);
        $this->actor = User::factory()->create(['business_id' => $business->id]);
        $this->actor->branches()->attach($this->branch->id);
        foreach (['orders.create', 'orders.view', 'orders.refund', 'inventory.view', 'inventory.adjust', 'reports.view'] as $name) {
            Permission::firstOrCreate(['name' => $name, 'guard_name' => 'web']);
            $this->actor->givePermissionTo($name);
        }
        $this->actingAs($this->actor);
    }

    private function payload(array $data = []): array
    {
        return $data + ['uuid' => (string) Str::uuid(), 'branch_id' => $this->branch->id];
    }

    private function open(float $cash = 20): int
    {
        return $this->postJson('/api/v1/shifts', $this->payload(['opening_cash' => $cash]))->assertCreated()->json('data.id');
    }

    private function order(float $amount = 10, string $method = 'cash'): Order
    {
        $order = Order::create(['uuid' => (string) Str::uuid(), 'branch_id' => $this->branch->id, 'user_id' => $this->actor->id, 'order_type' => 'takeaway', 'status' => 'completed', 'subtotal' => $amount, 'total' => $amount, 'completed_at' => now()]);
        Payment::create(['order_id' => $order->id, 'method' => $method, 'amount' => $amount, 'status' => 'completed', 'processed_by' => $this->actor->id]);
        return $order;
    }

    private function ingredient(string $name = 'Coffee', ?Branch $branch = null, string $unit = 'kg'): Ingredient
    {
        $u = Unit::firstOrCreate(['abbreviation' => $unit], ['name' => $unit, 'conversion_factor' => $unit === 'kg' ? 1000 : 1]);
        return Ingredient::create(['branch_id' => ($branch ?? $this->branch)->id, 'unit_id' => $u->id, 'name' => $name, 'reorder_threshold' => 1, 'is_active' => true]);
    }

    private function splitLatteSale(int $shift, int $milkStock = 1000): array
    {
        $category = Category::create(['name' => 'Coffee']);
        $product = Product::create(['category_id' => $category->id, 'name' => 'Latte',
            'base_price' => '3.50', 'is_active' => true]);
        $product->branches()->attach($this->branch->id, ['is_available' => true]);
        $beans = $this->ingredient('Beans', null, 'g');
        $milk = $this->ingredient('Milk', null, 'ml');
        foreach ([[$beans, 500, 18, 0.02], [$milk, $milkStock, 150, 0.002]] as [$ingredient, $stock, $usage, $cost]) {
            app(StockMovementService::class)->record($ingredient, 'purchase', $stock, $this->actor->id, 'Opening stock', null, $cost);
            RecipeItem::create(['branch_id' => $this->branch->id, 'product_id' => $product->id,
                'ingredient_id' => $ingredient->id, 'quantity_used' => $usage]);
        }
        return [$beans, $milk, $this->payload([
            'shift_id' => $shift, 'order_type' => 'takeaway',
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
            'discount_total' => '0.50', 'expected_total' => '6.50',
            'payment' => ['method' => 'split', 'payments' => [
                ['method' => 'cash', 'amount' => '2.25', 'tendered' => '5.00'],
                ['method' => 'qr', 'amount' => '4.25'],
            ]],
        ])];
    }

    public function test_shop_day_reconciles_sales_cancellation_loyalty_stock_and_cash(): void
    {
        $this->travelTo(\Illuminate\Support\Carbon::parse('2026-12-15 01:00:00 UTC'));
        $this->actor->givePermissionTo(Permission::firstOrCreate(['name' => 'orders.cancel', 'guard_name' => 'web']));
        $shift = $this->open(20);
        [$beans, $milk, $split] = $this->splitLatteSale($shift);
        $customer = \App\Models\Customer::forceCreate([
            'business_id' => $this->branch->business_id, 'branch_id' => $this->branch->id,
            'name' => 'Sample guest', 'phone' => '012345678',
        ]);
        \App\Models\LoyaltySetting::create([
            'branch_id' => $this->branch->id, 'is_enabled' => true, 'points_per_currency_unit' => 1,
            'points_per_reward_currency_unit' => 100, 'minimum_redeem_points' => 100, 'redemption_enabled' => true,
        ]);
        $bill = ['order_type' => 'takeaway', 'items' => $split['items']];
        $cash = $this->payload($bill + ['shift_id' => $shift, 'expected_total' => '7.00',
            'payment' => ['method' => 'cash', 'tendered' => '10.00']]);
        $cashId = $this->postJson('/api/v1/orders', $cash)->assertCreated()->json('data.id');
        $this->travel(2)->hours();
        $qr = $this->payload($bill + ['shift_id' => $shift, 'customer_id' => $customer->id,
            'expected_total' => '7.00', 'payment' => ['method' => 'qr']]);
        $qrId = $this->postJson('/api/v1/orders', $qr)->assertCreated()->json('data.id');
        $this->postJson('/api/v1/orders', $qr)->assertCreated()->assertJsonPath('data.id', $qrId);
        $this->travel(2)->hours();
        $this->postJson('/api/v1/orders', $split)->assertCreated();
        $table = \App\Models\RestaurantTable::create(['branch_id' => $this->branch->id,
            'name' => 'Sample table', 'capacity' => 4, 'status' => 'available', 'is_active' => true]);
        $held = $this->postJson('/api/v1/orders/hold', $this->payload([
            'order_type' => 'dine_in', 'table_id' => $table->id, 'items' => $split['items'],
        ]))->assertCreated()->json('data.id');
        $this->postJson("/api/v1/orders/$held/cancel")->assertOk()->assertJsonPath('data.status', 'cancelled');
        $this->assertSame('available', $table->fresh()->status);
        $refund = $this->payload(['amount' => '1.00', 'reason' => 'Service correction', 'inventory_disposition' => 'consumed']);
        foreach ([1, 2] as $attempt) {
            $this->postJson("/api/v1/orders/$cashId/refund", $refund)->assertOk();
        }
        $this->travel(5)->hours();
        $this->assertDatabaseCount('payment_refunds', 1);
        $this->assertDatabaseCount('payments', 4);
        $this->assertDatabaseCount('loyalty_transactions', 1);
        $this->assertDatabaseHas('loyalty_transactions', ['customer_id' => $customer->id, 'order_id' => $qrId, 'points' => 7]);
        $this->assertEquals(392, $beans->fresh()->current_stock);
        $this->assertEquals(100, $milk->fresh()->current_stock);
        $this->postJson("/api/v1/shifts/$shift/close", $this->payload(['counted_cash' => '28.25']))
            ->assertOk()->assertJsonPath('data.cash_sales', 9.25)->assertJsonPath('data.difference', '0.00');
        $url = "/api/v1/reports/sales?branch_id={$this->branch->id}&period=today";
        $this->getJson($url)->assertOk()->assertJsonPath('data.summary.total_orders', 3)
            ->assertJsonPath('data.summary.gross_sales', '21.00')->assertJsonPath('data.summary.discounts', '0.50')
            ->assertJsonPath('data.summary.total_sales', '20.50')->assertJsonPath('data.summary.refunds', '1.00')
            ->assertJsonPath('data.summary.net_sales', '19.50')->assertJsonPath('data.summary.payment_difference', '0.00');
        $this->getJson($url.'&report=profit')->assertOk()->assertJsonPath('data.summary.cogs', '3.960000')
            ->assertJsonPath('data.summary.gross_profit', '15.540000');
    }

    public function test_daily_sales_profit_and_expenses_reconcile_after_discount_and_consumed_refund(): void
    {
        // 00:15 in Phnom Penh on the 16th, still the 15th in UTC.
        $this->travelTo(\Illuminate\Support\Carbon::parse('2026-12-15 17:15:00 UTC'));
        $this->actor->givePermissionTo(Permission::firstOrCreate(['name' => 'expenses.manage', 'guard_name' => 'web']));
        $category = \App\Models\ExpenseCategory::forceCreate([
            'business_id' => $this->branch->business_id, 'name' => 'Utilities',
        ]);
        $shift = $this->open();
        [$beans, $milk, $sale] = $this->splitLatteSale($shift);
        $id = $this->postJson('/api/v1/orders', $sale)->assertCreated()->json('data.id');
        $refund = $this->payload(['amount' => '1.00', 'reason' => 'Service correction', 'inventory_disposition' => 'consumed']);
        $this->postJson("/api/v1/orders/$id/refund", $refund)->assertOk();
        $this->postJson("/api/v1/orders/$id/refund", $refund)->assertOk();
        foreach (['2026-12-15' => '8.00', '2026-12-16' => '1.25'] as $date => $amount) {
            $expense = $this->payload(['category_id' => $category->id, 'amount' => $amount, 'spent_at' => $date]);
            $this->postJson('/api/v1/expenses', $expense)->assertCreated();
            $this->postJson('/api/v1/expenses', $expense)->assertCreated();
        }
        $this->assertDatabaseCount('expenses', 2);
        $this->assertDatabaseCount('payment_refunds', 1);
        $this->assertEquals(464, $beans->fresh()->current_stock);
        $this->assertEquals(700, $milk->fresh()->current_stock);
        $url = "/api/v1/reports/sales?branch_id={$this->branch->id}&period=today";
        $this->getJson($url)->assertOk()
            ->assertJsonPath('data.summary.total_orders', 1)
            ->assertJsonPath('data.summary.gross_sales', '7.00')
            ->assertJsonPath('data.summary.discounts', '0.50')
            ->assertJsonPath('data.summary.total_sales', '6.50')
            ->assertJsonPath('data.summary.refunds', '1.00')
            ->assertJsonPath('data.summary.net_sales', '5.50')
            ->assertJsonPath('data.summary.payment_difference', '0.00');
        $profit = $this->getJson($url.'&report=profit')->assertOk()
            ->assertJsonPath('data.summary.revenue', '5.50')
            ->assertJsonPath('data.summary.cogs', '1.320000')
            ->assertJsonPath('data.summary.gross_profit', '4.180000')
            ->assertJsonPath('data.summary.margin_percent', '76.00');
        $expenses = $this->getJson("/api/v1/expenses/summary?branch_id={$this->branch->id}")
            ->assertOk()->assertJsonPath('data.today', 1.25);
        // Expenses are reported separately from gross profit.
        $this->assertSame(293, (int) round(100 * $profit->json('data.summary.gross_profit'))
            - (int) round(100 * $expenses->json('data.today')));
    }

    public function test_split_sale_and_later_shift_restock_reconcile_once_at_original_recipe_quantities(): void
    {
        $shift = $this->open(20);
        [$beans, $milk, $sale] = $this->splitLatteSale($shift);
        $id = $this->postJson('/api/v1/orders', $sale)->assertCreated()->json('data.id');
        $this->postJson('/api/v1/orders', $sale)->assertCreated()->assertJsonPath('data.id', $id);
        $this->assertDatabaseCount('payments', 2);
        $this->assertDatabaseCount('stock_movements', 4);
        $this->assertEquals(464, $beans->fresh()->current_stock);
        $this->assertEquals(700, $milk->fresh()->current_stock);
        $line = OrderItem::where('order_id', $id)->sole();
        $this->assertEquals(1.32, $line->ingredient_cost);
        $this->postJson("/api/v1/shifts/$shift/close", $this->payload(['counted_cash' => '22.25']))
            ->assertOk()->assertJsonPath('data.cash_sales', 2.25)->assertJsonPath('data.difference', '0.00');

        $next = $this->open(10);
        RecipeItem::where('ingredient_id', $beans->id)->update(['quantity_used' => 20]);
        $refund = $this->payload(['amount' => '6.50', 'reason' => 'Not prepared', 'inventory_disposition' => 'restock']);
        for ($attempt = 0; $attempt < 2; $attempt++) {
            $this->postJson("/api/v1/orders/$id/refund", $refund)->assertOk()->assertJsonPath('data.net_paid', 0);
        }
        $this->assertDatabaseCount('payment_refunds', 2);
        $this->assertDatabaseCount('stock_movements', 6);
        $this->assertEquals(500, $beans->fresh()->current_stock);
        $this->assertEquals(1000, $milk->fresh()->current_stock);
        $this->assertSame($line->recipe_usage_snapshot, $line->fresh()->recipe_usage_snapshot);
        $this->postJson("/api/v1/shifts/$next/close", $this->payload(['counted_cash' => '7.75']))
            ->assertOk()->assertJsonPath('data.cash_refunds', 2.25)->assertJsonPath('data.difference', '0.00');
        $this->getJson("/api/v1/shifts?branch_id={$this->branch->id}&shift_id=$shift")
            ->assertOk()->assertJsonPath('data.0.live_expected_cash', 22.25)->assertJsonPath('data.0.cash_refunds', 0);
    }

    public function test_insufficient_milk_rolls_back_the_entire_split_sale_and_drawer(): void
    {
        $shift = $this->open(20);
        [$beans, $milk, $sale] = $this->splitLatteSale($shift, 299);
        $this->postJson('/api/v1/orders', $sale)->assertUnprocessable()
            ->assertJsonPath('message', 'Insufficient stock for Milk. Check the recipe or replenish stock before retrying.');
        foreach (['orders', 'order_items', 'payments'] as $table) {
            $this->assertDatabaseCount($table, 0);
        }
        $this->assertDatabaseCount('stock_movements', 2);
        $this->assertEquals(500, $beans->fresh()->current_stock);
        $this->assertEquals(299, $milk->fresh()->current_stock);
        $this->postJson("/api/v1/shifts/$shift/close", $this->payload(['counted_cash' => 20]))
            ->assertOk()->assertJsonPath('data.difference', '0.00');
    }

    public function test_retry_after_replenishment_accepts_the_original_sale_once_at_exact_stock(): void
    {
        $shift = $this->open(20);
        [$beans, $milk, $sale] = $this->splitLatteSale($shift, 299);
        $this->postJson('/api/v1/orders', $sale)->assertUnprocessable();
        app(StockMovementService::class)->record($milk, 'purchase', 1, $this->actor->id, 'Replenishment', null, 0.002);
        $id = $this->postJson('/api/v1/orders', $sale)->assertCreated()->json('data.id');
        $this->postJson('/api/v1/orders', $sale)->assertCreated()->assertJsonPath('data.id', $id);
        $this->assertDatabaseCount('orders', 1);
        $this->assertDatabaseCount('payments', 2);
        $this->assertDatabaseCount('stock_movements', 5);
        $this->assertEquals(0, $milk->fresh()->current_stock);
        $this->assertEquals(464, $beans->fresh()->current_stock);
        $this->postJson("/api/v1/shifts/$shift/close", $this->payload(['counted_cash' => '22.25']))
            ->assertOk()->assertJsonPath('data.difference', '0.00');
    }

    public function test_open_is_idempotent_and_conflicting_payload_is_rejected(): void
    {
        $input = $this->payload(['opening_cash' => 20]);
        $id = $this->postJson('/api/v1/shifts', $input)->assertCreated()->json('data.id');
        $this->postJson('/api/v1/shifts', $input)->assertCreated()->assertJsonPath('data.id', $id);
        $this->postJson('/api/v1/shifts', array_replace($input, ['opening_cash' => 30]))->assertConflict();
        $this->postJson('/api/v1/shifts', $this->payload(['opening_cash' => 0]))->assertConflict();
        $this->assertDatabaseCount('cashier_shifts', 1);
    }

    public function test_shift_tracks_net_cash_and_requires_difference_reason(): void
    {
        $id = $this->open();
        $order = $this->order();
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 3, 'reason' => 'Goodwill', 'inventory_disposition' => 'consumed']))->assertOk();
        $this->postJson("/api/v1/shifts/$id/movements", $this->payload(['type' => 'out', 'amount' => 2, 'reason' => 'Petty cash']))->assertOk()->assertJsonPath('data.live_expected_cash', 25);
        $this->postJson("/api/v1/shifts/$id/close", $this->payload(['counted_cash' => 24]))->assertUnprocessable();
        $input = $this->payload(['counted_cash' => 24, 'reason' => 'Short by one dollar']);
        $this->postJson("/api/v1/shifts/$id/close", $input)->assertOk()->assertJsonPath('data.difference', '-1.00');
        $this->postJson("/api/v1/shifts/$id/close", $input)->assertOk();
        $this->postJson("/api/v1/shifts/$id/movements", $this->payload(['type' => 'in', 'amount' => 1, 'reason' => 'Too late']))->assertConflict();
        $this->postJson("/api/v1/shifts/$id/review", $this->payload())->assertOk();
    }

    public function test_retries_do_not_refund_twice_and_over_refund_is_rejected(): void
    {
        $this->open();
        $order = $this->order();
        $input = $this->payload(['amount' => 4, 'reason' => 'Correction', 'inventory_disposition' => 'consumed']);
        $this->postJson("/api/v1/orders/{$order->id}/refund", $input)->assertOk()->assertJsonPath('data.net_paid', 6);
        $this->postJson("/api/v1/orders/{$order->id}/refund", $input)->assertOk()->assertJsonPath('data.net_paid', 6);
        $this->assertDatabaseCount('payment_refunds', 1);
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 7, 'reason' => 'Too much', 'inventory_disposition' => 'consumed']))->assertUnprocessable();
        $this->assertDatabaseHas('payments', ['order_id' => $order->id, 'amount' => 10, 'status' => 'partially_refunded']);
    }

    public function test_consumed_refund_keeps_inventory_and_full_restock_reverses_it_once(): void
    {
        $this->open();
        $order = $this->order();
        $ingredient = $this->ingredient();
        $stock = app(StockMovementService::class);
        $stock->record($ingredient, 'purchase', 2, $this->actor->id, 'Opening stock', null, 10);
        $stock->record($ingredient, 'sale_deduction', -0.2, $this->actor->id, 'Sale', $order);
        $input = $this->payload(['amount' => 10, 'reason' => 'Not prepared', 'inventory_disposition' => 'restock']);
        $this->postJson("/api/v1/orders/{$order->id}/refund", $input)->assertOk();
        $this->postJson("/api/v1/orders/{$order->id}/refund", $input)->assertOk();
        $this->assertEquals(2, $ingredient->fresh()->current_stock);
    }

    public function test_wastage_refund_reclassifies_consumption_without_restoring_stock(): void
    {
        $this->open(); $order = $this->order(); $ingredient = $this->ingredient();
        $stock = app(StockMovementService::class);
        $stock->record($ingredient, 'purchase', 2, $this->actor->id, 'Opening', null, 10);
        $stock->record($ingredient, 'sale_deduction', -0.2, $this->actor->id, 'Sale', $order);
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 10, 'reason' => 'Discarded drink', 'inventory_disposition' => 'wastage']))->assertOk();
        $this->assertEquals(1.8, $ingredient->fresh()->current_stock);
        $this->assertDatabaseHas('stock_movements', ['ingredient_id' => $ingredient->id, 'type' => 'wastage', 'quantity' => -0.2]);
    }

    public function test_partial_refund_cannot_restock_and_cash_refund_requires_open_shift(): void
    {
        $order = $this->order();
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 2, 'reason' => 'Partial', 'inventory_disposition' => 'restock']))->assertUnprocessable();
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 2, 'reason' => 'Partial', 'inventory_disposition' => 'consumed']))->assertConflict();
        $this->assertDatabaseCount('payment_refunds', 0);
    }

    public function test_additional_charge_preserves_original_payment_and_replays(): void
    {
        $this->open(); $order = $this->order();
        $input = $this->payload(['amount' => 2, 'method' => 'cash', 'tendered' => 5, 'reason' => 'Service correction']);
        $this->postJson("/api/v1/orders/{$order->id}/additional-charge", $input)->assertOk()->assertJsonPath('data.paid', 12);
        $this->postJson("/api/v1/orders/{$order->id}/additional-charge", $input)->assertOk();
        $this->assertDatabaseCount('payments', 2);
        $this->assertDatabaseHas('payments', ['order_id' => $order->id, 'amount' => 10]);
        $this->assertEquals(10, $order->fresh()->total);
        $this->assertEquals(2, $order->fresh()->supplemental_total);
    }

    public function test_count_conflicts_with_changed_stock_and_replays_without_double_adjustment(): void
    {
        $ingredient = $this->ingredient();
        app(StockMovementService::class)->record($ingredient, 'purchase', 2, $this->actor->id);
        $input = $this->payload(['ingredient_id' => $ingredient->id, 'expected_stock' => 2, 'counted_stock' => 1.5, 'reason' => 'Weekly count']);
        $this->postJson('/api/v1/stock/count', $input)->assertOk();
        $this->postJson('/api/v1/stock/count', $input)->assertOk();
        $this->postJson('/api/v1/stock/count', $this->payload(['ingredient_id' => $ingredient->id, 'expected_stock' => 2, 'counted_stock' => 1, 'reason' => 'Stale']))->assertConflict();
        $this->assertEquals(1.5, $ingredient->fresh()->current_stock);
        $this->assertDatabaseCount('stock_movements', 2);
    }

    public function test_transfer_converts_units_and_updates_both_balances_once(): void
    {
        $other = Branch::create(['business_id' => $this->actor->business_id, 'name' => 'Other', 'code' => 'OP-02']);
        $this->actor->branches()->attach($other->id);
        $from = $this->ingredient(); $to = $this->ingredient('Coffee', $other, 'g');
        app(StockMovementService::class)->record($from, 'purchase', 2, $this->actor->id, null, null, 10);
        $input = $this->payload(['source_ingredient_id' => $from->id, 'destination_ingredient_id' => $to->id, 'quantity' => 0.5, 'reason' => 'Delivery']);
        $this->postJson('/api/v1/stock/transfer', $input)->assertOk();
        $this->postJson('/api/v1/stock/transfer', $input)->assertOk();
        $this->assertEquals(1.5, $from->fresh()->current_stock);
        $this->assertEquals(500, $to->fresh()->current_stock);
        $this->assertEquals(0.01, $to->fresh()->average_unit_cost);
    }

    public function test_foreign_branch_and_operator_are_rejected(): void
    {
        $foreign = Branch::create(['business_id' => Business::factory()->create()->id, 'name' => 'Foreign', 'code' => 'OP-X']);
        $this->postJson('/api/v1/shifts', $this->payload(['branch_id' => $foreign->id, 'opening_cash' => 0]))->assertForbidden();
        $this->postJson('/api/v1/shifts', $this->payload(['opening_cash' => 0, 'expected_user_id' => $this->actor->id + 100]))->assertForbidden();
    }

    public function test_cashier_without_refund_permission_cannot_issue_refund(): void
    {
        $order = $this->order(); $this->actor->revokePermissionTo('orders.refund');
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 10, 'reason' => 'No permission', 'inventory_disposition' => 'consumed']))->assertForbidden();
    }

    public function test_closed_original_shift_rejects_late_payment(): void
    {
        $id = $this->open();
        $this->postJson("/api/v1/shifts/$id/close", $this->payload(['counted_cash' => 20]))->assertOk();
        $this->open();
        $request = \Illuminate\Http\Request::create('/api/v1/orders', 'POST', ['shift_id' => $id]);
        $this->app->instance('request', $request);
        $this->expectException(\Symfony\Component\HttpKernel\Exception\HttpException::class);
        app(\App\Services\ShiftService::class)->paymentShift($this->branch->id, $this->actor->id);
    }

    public function test_variant_recipe_multiplier_snapshots_cost_and_usage(): void
    {
        $ingredient = $this->ingredient();
        app(StockMovementService::class)->record($ingredient, 'purchase', 2, $this->actor->id, null, null, 10);
        $category = Category::create(['business_id' => $this->actor->business_id, 'name' => 'Coffee']);
        $product = Product::create(['business_id' => $this->actor->business_id, 'category_id' => $category->id, 'name' => 'Latte', 'base_price' => 5, 'is_active' => true]);
        $variant = ProductVariant::create(['product_id' => $product->id, 'name' => 'Large', 'price_delta' => 1, 'recipe_multiplier' => 2, 'is_active' => true]);
        RecipeItem::create(['branch_id' => $this->branch->id, 'product_id' => $product->id, 'ingredient_id' => $ingredient->id, 'quantity_used' => 0.1]);
        $order = $this->order();
        $item = OrderItem::create(['order_id' => $order->id, 'product_id' => $product->id, 'product_variant_id' => $variant->id, 'quantity' => 2, 'unit_price' => 6]);
        app(SaleInventoryService::class)->deductForOrder($order, $this->actor->id);
        $this->assertEquals(1.6, $ingredient->fresh()->current_stock);
        $this->assertEquals(4, $item->fresh()->ingredient_cost);
        RecipeItem::query()->update(['quantity_used' => 0.2]);
        $this->assertEquals(4, $item->fresh()->ingredient_cost);
    }

    public function test_report_uses_branch_local_dates_and_refund_movement_dates(): void
    {
        $this->travelTo(\Carbon\Carbon::parse('2026-10-12 16:59:00', 'UTC'));
        $this->open();
        $order = $this->order();
        $ingredient = $this->ingredient();
        $stock = app(StockMovementService::class);
        $stock->record($ingredient, 'purchase', 2, $this->actor->id, null, null, 10);
        $stock->record($ingredient, 'sale_deduction', -0.2, $this->actor->id, null, $order);
        $this->getJson('/api/v1/reports/operations?branch_id='.$this->branch->id.'&date_from=2026-10-12&date_to=2026-10-12')
            ->assertOk()->assertJsonPath('data.gross_sales', 10)->assertJsonPath('data.known_ingredient_cost', 2)->assertJsonPath('data.ingredient_margin', 8);
        // Midnight in Phnom Penh is 17:00 UTC. Refund activity belongs to the next local day.
        $this->travelTo(\Carbon\Carbon::parse('2026-10-12 17:01:00', 'UTC'));
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 10, 'reason' => 'Not prepared', 'inventory_disposition' => 'restock']))->assertOk();
        $this->getJson('/api/v1/reports/operations?branch_id='.$this->branch->id.'&date_from=2026-10-13&date_to=2026-10-13')
            ->assertOk()->assertJsonPath('data.gross_sales', 0)->assertJsonPath('data.refunds', 10)->assertJsonPath('data.known_ingredient_cost', -2)->assertJsonPath('data.ingredient_margin', -8);
        $this->getJson('/api/v1/reports/operations?branch_id='.$this->branch->id.'&date_from=2026-10-12&date_to=2026-10-12')
            ->assertOk()->assertJsonPath('data.refunds', 0)->assertJsonPath('data.gross_sales', 10);
        $this->travelBack();
    }

    public function test_unpriced_consumption_prevents_false_margin(): void
    {
        $order = $this->order();
        $ingredient = $this->ingredient();
        $stock = app(StockMovementService::class);
        $stock->record($ingredient, 'purchase', 2, $this->actor->id);
        $stock->record($ingredient, 'sale_deduction', -0.2, $this->actor->id, null, $order);
        $day = now('Asia/Phnom_Penh')->toDateString();
        $this->getJson('/api/v1/reports/operations?branch_id='.$this->branch->id.'&date_from='.$day.'&date_to='.$day)
            ->assertOk()->assertJsonPath('data.unknown_cost_movements', 1)->assertJsonPath('data.ingredient_margin', null)->assertJsonPath('data.unassigned_cash_payments', 1);
    }

    public function test_partial_refunds_reverse_points_once_and_future_earnings_repay_debt(): void
    {
        $this->open();
        $customer = \App\Models\Customer::create(['branch_id' => $this->branch->id, 'name' => 'Regular']);
        \App\Models\LoyaltySetting::create(['branch_id' => $this->branch->id, 'is_enabled' => true, 'points_per_currency_unit' => 1]);
        $order = $this->order();
        $order->update(['customer_id' => $customer->id]);
        $loyalty = app(\App\Services\LoyaltyService::class);
        $loyalty->awardForOrder($order);
        $account = $customer->loyaltyAccount()->firstOrFail();
        $account->update(['points_balance' => 2, 'lifetime_redeemed' => 8]);
        $partial = $this->payload(['amount' => 4, 'reason' => 'Partial correction', 'inventory_disposition' => 'consumed']);
        $this->postJson("/api/v1/orders/{$order->id}/refund", $partial)->assertOk();
        $this->postJson("/api/v1/orders/{$order->id}/refund", $partial)->assertOk();
        $this->assertEquals(0, $account->fresh()->points_balance);
        $this->assertEquals(2, $account->fresh()->refund_points_debt);
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 6, 'reason' => 'Remaining correction', 'inventory_disposition' => 'consumed']))->assertOk();
        $this->assertEquals(8, $account->fresh()->refund_points_debt);
        $next = $this->order();
        $next->update(['customer_id' => $customer->id]);
        $loyalty->awardForOrder($next);
        $loyalty->awardForOrder($next);
        $this->assertEquals(2, $account->fresh()->points_balance);
        $this->assertEquals(0, $account->fresh()->refund_points_debt);
    }


    public function test_transfer_cannot_write_to_an_unassigned_branch_and_rolls_back(): void
    {
        $other = Branch::create(['business_id' => $this->actor->business_id, 'name' => 'Restricted', 'code' => 'OP-R']);
        $from = $this->ingredient();
        $to = $this->ingredient('Coffee', $other);
        app(StockMovementService::class)->record($from, 'purchase', 2, $this->actor->id);
        $this->postJson('/api/v1/stock/transfer', $this->payload(['source_ingredient_id' => $from->id, 'destination_ingredient_id' => $to->id, 'quantity' => 0.5, 'reason' => 'Forbidden destination']))->assertNotFound();
        $this->assertEquals(2, $from->fresh()->current_stock);
        $this->assertDatabaseHas('ingredients', ['id' => $to->id, 'current_stock' => 0]);
        $this->assertDatabaseCount('stock_movements', 1);
        $this->assertDatabaseCount('operation_requests', 0);
    }

    public function test_wastage_refund_preserves_original_cost_after_new_purchases(): void
    {
        $this->open();
        $order = $this->order();
        $ingredient = $this->ingredient();
        $stock = app(StockMovementService::class);
        $stock->record($ingredient, 'purchase', 2, $this->actor->id, null, null, 10);
        $stock->record($ingredient, 'sale_deduction', -0.2, $this->actor->id, null, $order);
        $stock->record($ingredient, 'purchase', 1, $this->actor->id, null, null, 20);
        $before = $ingredient->fresh()->average_unit_cost;
        $this->postJson("/api/v1/orders/{$order->id}/refund", $this->payload(['amount' => 10, 'reason' => 'Discarded', 'inventory_disposition' => 'wastage']))->assertOk();
        $this->assertEquals(2.8, $ingredient->fresh()->current_stock);
        $this->assertEquals($before, $ingredient->fresh()->average_unit_cost);
        $this->assertDatabaseHas('stock_movements', ['ingredient_id' => $ingredient->id, 'type' => 'wastage', 'quantity' => -0.2, 'unit_cost' => 10]);
    }

}
