<?php

namespace Tests\Feature;

use App\Models\{Ingredient, User};
use Database\Seeders\IntegrationFixtureSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class StaffRoleTest extends TestCase
{
    use RefreshDatabase;

    public function test_single_branch_manager_cannot_write_to_another_branch_in_the_same_business(): void
    {
        $this->seed(IntegrationFixtureSeeder::class);
        $manager = User::where('email', 'branch-a@ci.invalid')->firstOrFail();
        $other = User::where('email', 'branch-both@ci.invalid')->firstOrFail()
            ->branches()->where('code', 'CI-OFF-B')->firstOrFail();
        $milk = Ingredient::where('branch_id', $other->id)->sole();
        $product = \App\Models\Product::where('name', 'CI Offline Stable Latte')->sole();
        $this->actingAs($manager);
        $intent = fn () => ['branch_id' => $other->id, 'uuid' => (string) Str::uuid()];
        $this->postJson('/api/v1/shifts', $intent() + ['opening_cash' => 20])->assertForbidden();
        $this->postJson('/api/v1/orders', $intent() + [
            'order_type' => 'takeaway',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
            'payment' => ['method' => 'cash', 'tendered' => 5],
        ])->assertForbidden();
        $this->postJson("/api/v1/ingredients/$milk->id/movements", $intent() + [
            'type' => 'adjustment', 'quantity' => 1, 'reason' => 'Count correction',
        ])->assertNotFound();
        $this->assertDatabaseCount('orders', 0);
        $this->assertDatabaseCount('payments', 0);
        $this->assertDatabaseCount('cashier_shifts', 0);
        $this->assertDatabaseHas('ingredients', ['id' => $milk->id, 'current_stock' => 20]);
        $this->assertDatabaseMissing('stock_movements', ['branch_id' => $other->id, 'quantity' => 1]);
    }

    public function test_seeded_staff_roles_enforce_same_branch_stock_and_shift_permissions(): void
    {
        $this->seed(IntegrationFixtureSeeder::class);
        $cashier = User::where('email', 'approval-cashier@ci.invalid')->firstOrFail();
        $manager = User::where('email', 'manager@ci.invalid')->firstOrFail();
        $milk = Ingredient::where('name', 'CI Approval Milk')->firstOrFail();
        $branch = $milk->branch_id;
        $intent = fn () => ['branch_id' => $branch, 'uuid' => (string) Str::uuid()];
        $this->actingAs($cashier);
        $this->getJson("/api/v1/ingredients?branch_id=$branch")->assertOk();
        $stock = "/api/v1/ingredients/$milk->id/movements";
        $adjustment = $intent() + ['type' => 'adjustment', 'quantity' => 1, 'reason' => 'Count correction'];
        $this->postJson($stock, $adjustment)->assertForbidden();
        $this->assertEquals(20, $milk->fresh()->current_stock);
        $shift = $this->postJson('/api/v1/shifts', $intent() + ['opening_cash' => 20])
            ->assertCreated()->json('data.id');
        $this->actingAs($manager);
        $close = "/api/v1/shifts/$shift/close";
        $this->postJson($close, $intent() + ['counted_cash' => 20])->assertNotFound();
        $this->assertDatabaseHas('cashier_shifts', ['id' => $shift, 'status' => 'open']);
        $this->actingAs($cashier);
        $this->postJson($close, $intent() + ['counted_cash' => 20])->assertOk();
        $review = "/api/v1/shifts/$shift/review";
        $this->postJson($review, $intent())->assertForbidden();
        $this->assertDatabaseHas('cashier_shifts', ['id' => $shift, 'reviewed_by' => null]);
        $this->actingAs($manager);
        $this->postJson($review, $intent())->assertOk()->assertJsonPath('data.reviewed_by', $manager->id);
        $this->postJson($stock, $adjustment)->assertSuccessful();
        $this->assertEquals(21, $milk->fresh()->current_stock);
    }
}
