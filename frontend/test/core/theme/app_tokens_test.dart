import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/theme/app_tokens.dart';

void main() {
  test('spacing follows the shared layout scale', () {
    expect(
      [
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
      ],
      [4, 8, 12, 16, 24, 32],
    );
  });

  test('corner radii preserve the component hierarchy', () {
    expect(AppRadius.small, 12);
    expect(AppRadius.control, 14);
    expect(AppRadius.panel, 16);
    expect(AppRadius.card, 18);
    expect(AppRadius.featured, 20);
    expect(AppRadius.dialog, 24);
  });

  test('standard controls retain accessible touch targets', () {
    expect(AppSizes.touchTarget, greaterThanOrEqualTo(48));
  });

  test('POS actions retain larger touch targets', () {
    expect(AppSizes.posActionHeight, greaterThanOrEqualTo(56));
    expect(
      AppSizes.posActionHeight,
      greaterThan(AppSizes.touchTarget),
    );
  });

  test('shared component dimensions remain consistent', () {
    expect(AppSizes.icon, 24);
    expect(AppSizes.loadingIndicator, 18);
    expect(AppSizes.navigationHeight, 80);
  });
}
