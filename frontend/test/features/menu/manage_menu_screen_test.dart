import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:go_router/go_router.dart';
import 'package:top_coffee_pos/features/products/presentation/product_form_screen.dart';
import 'package:top_coffee_pos/features/subscription/domain/subscription_models.dart';
import 'package:top_coffee_pos/core/branch/current_branch_provider.dart';
import 'package:top_coffee_pos/core/theme/app_theme.dart';
import 'package:top_coffee_pos/features/auth/data/auth_repository.dart';
import 'package:top_coffee_pos/features/auth/domain/auth_models.dart';
import 'package:top_coffee_pos/features/menu/presentation/manage_menu_screen.dart';
import 'package:top_coffee_pos/features/menu/data/menu_repository.dart';
import 'package:top_coffee_pos/features/menu/presentation/menu_editor_screen.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/inline_discount_controls.dart'
    show InlineDiscountControls;
import 'package:top_coffee_pos/features/subscription/data/subscription_repository.dart';
import '../../presentation/ui_polish_test.dart' show savePreview;

class MenuAuth extends Mock implements AuthRepository {}

class MenuSubscription extends Mock implements SubscriptionRepository {}

class _DiscountRepository extends Mock implements MenuRepository {}

const branch = BranchSummary(id: 1, name: 'Riverside', code: 'PP-01');
const user = AuthenticatedUser(
  id: 1,
  name: 'Manager',
  email: 'menu@example.invalid',
  roles: ['manager'],
  permissions: ['products.manage'],
  branches: [branch],
);
final catalog = <String, dynamic>{
  'products': [],
  'categories': [
    {'id': 1, 'name': 'Coffee', 'sort_order': 0, 'is_active': true},
  ],
  'ingredients': [],
  'discounts': [],
  'modifiers': [],
};

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  testWidgets(
      'saving a custom POS preset refreshes offers without changing the order',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = MenuAuth();
    when(() => auth.hasStoredToken()).thenAnswer((_) async => true);
    when(() => auth.getCurrentUser()).thenAnswer((_) async => user);
    final subscription = MenuSubscription();
    when(() => subscription.getSubscription())
        .thenAnswer((_) async => SubscriptionDetails.fromJson(const {
              'plan': null,
              'branch_usage': {'current': 1},
              'subscription': {
                'status': 'active',
                'can_modify': true,
                'is_active': true,
                'is_expired': false
              },
            }));
    final menu = _DiscountRepository();
    final offers = <MenuRecord>[];
    when(() => menu.save('discounts', branch.id, any()))
        .thenAnswer((call) async {
      offers.add({...call.positionalArguments.last as MenuRecord, 'id': 9});
    });
    var applied = false;
    await tester.pumpWidget(ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          subscriptionRepositoryProvider.overrideWithValue(subscription),
          menuRepositoryProvider.overrideWithValue(menu),
          discountOffersProvider(branch.id)
              .overrideWith((_) async => List.of(offers)),
          currentBranchProvider.overrideWith((ref) =>
              CurrentBranchNotifier(ref, listenToAuth: false)
                ..selectBranch(branch)),
        ],
        child: MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
          child: InlineDiscountControls(
              subtotal: 4,
              discountTotal: 0,
              selectedOffer: null,
              onChanged: (_, offer) => applied = true),
        )))));
    await tester.tap(find.text('No discount'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '.29');
    await tester.tap(find.text('Save as Preset'));
    await tester.pumpAndSettle();
    expect(find.text('All branches'), findsNothing);
    expect(find.text('0.29'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'), 'Local offer');
    await tester.tap(find.text('Save Discount'));
    await tester.pumpAndSettle();
    expect(offers.single['value'], '0.29');
    expect(offers.single['type'], 'fixed');
    expect(offers.single['all_branches'], false);
    expect(applied, isFalse);
    expect(find.text('Local offer'), findsOneWidget);
  });

  for (final type in ['percent', 'fixed']) {
    testWidgets('phone saves a branch $type discount from the menu editor',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _DiscountRepository();
      when(() => repository.save('discounts', branch.id, any()))
          .thenAnswer((_) async {});
      await tester.pumpWidget(ProviderScope(
        overrides: [
          menuRepositoryProvider.overrideWithValue(repository),
          currentBranchProvider.overrideWith((ref) =>
              CurrentBranchNotifier(ref, listenToAuth: false)
                ..selectBranch(branch)),
        ],
        child: const MaterialApp(home: Scaffold()),
      ));
      Navigator.of(tester.element(find.byType(Scaffold))).push<void>(
        MaterialPageRoute(
            builder: (_) =>
                MenuEditorScreen(section: 'Discounts', catalog: catalog)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Name'), 'Lunch');
      if (type == 'fixed') {
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fixed amount').last);
        await tester.pumpAndSettle();
      }
      final value = type == 'fixed' ? '1.25' : '15';
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Value'), value);
      final save = find.widgetWithText(FilledButton, 'Save Discount');
      expect(save.hitTestable(), findsOneWidget);
      await tester.pumpAndSettle();
      verifyNever(() => repository.save(any(), any(), any()));
      await tester.tap(save);
      await tester.pumpAndSettle();
      final saved =
          verify(() => repository.save('discounts', branch.id, captureAny()))
              .captured
              .single as MenuRecord;
      expect(saved['name'], 'Lunch');
      expect(saved['type'], type);
      expect(saved['value'], value);
      expect(saved['all_branches'], false);
      expect(find.byType(MenuEditorScreen), findsNothing);
    });
  }

  for (final width in [360.0, 800.0]) {
    for (final scale in [1.0, 2.0]) {
      for (final dark in [false, true]) {
        testWidgets('menu fits $width text $scale dark $dark', (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 1000));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final auth = MenuAuth();
          when(() => auth.hasStoredToken()).thenAnswer((_) async => true);
          when(() => auth.getCurrentUser()).thenAnswer((_) async => user);
          final key = GlobalKey();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authRepositoryProvider.overrideWithValue(auth),
                currentBranchProvider.overrideWith(
                  (ref) => CurrentBranchNotifier(ref, listenToAuth: false)
                    ..selectBranch(branch),
                ),
              ],
              child: MaterialApp(
                theme: dark ? AppTheme.dark : AppTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: RepaintBoundary(
                  key: key,
                  child: const ManageMenuScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await savePreview(tester, key, 'manage-menu-$width-$scale-$dark');
          for (final section in [
            'Items',
            'Combos',
            'Categories',
            'Discounts',
            'Modifiers',
          ]) {
            await tester.scrollUntilVisible(
              find.text(section),
              180,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            expect(find.text(section).hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
          await savePreview(
            tester,
            key,
            'manage-menu-scrolled-$width-$scale-$dark',
          );
        });
      }
    }
  }

  for (final width in [360.0, 800.0]) {
    for (final dark in [false, true]) {
      testWidgets('section search is clearable at $width dark $dark', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final key = GlobalKey();
        final subscription = MenuSubscription();
        when(
          () => subscription.getSubscription(),
        ).thenAnswer((_) async => throw Exception('Read-only preview'));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              subscriptionRepositoryProvider.overrideWithValue(subscription),
              menuDataProvider.overrideWith((ref) async => catalog),
            ],
            child: MaterialApp(
              theme: dark ? AppTheme.dark : AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: RepaintBoundary(
                key: key,
                child: const MenuSectionScreen(section: 'Categories'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Coffee'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '  coffee  ');
        await tester.pumpAndSettle();
        expect(find.text('Coffee'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'tea');
        await tester.pumpAndSettle();
        expect(find.text('No matches for “tea”.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await savePreview(tester, key, 'menu-search-empty-$width-$dark');
        await tester.tap(find.byTooltip('Clear search'));
        await tester.pumpAndSettle();
        expect(find.text('Coffee'), findsOneWidget);
        expect(find.text('1 entry shown'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await savePreview(tester, key, 'menu-section-$width-$dark');
      });
    }
  }

  testWidgets(
    'saved menu item opens its real edit form from row and action menu',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = MenuAuth();
      when(() => auth.hasStoredToken()).thenAnswer((_) async => true);
      when(() => auth.getCurrentUser()).thenAnswer((_) async => user);
      final subscription = MenuSubscription();
      when(() => subscription.getSubscription()).thenAnswer(
        (_) async => SubscriptionDetails.fromJson(const {
          'plan': null,
          'branch_usage': {'current': 1},
          'subscription': {
            'status': 'active',
            'can_modify': true,
            'is_active': true,
            'is_expired': false,
          },
        }),
      );
      ProductFormArgs? opened;
      final router = GoRouter(
        initialLocation: '/manage-menu',
        routes: [
          GoRoute(
            path: '/manage-menu',
            builder: (_, __) => const ManageMenuScreen(),
          ),
          GoRoute(
            path: '/products/form',
            builder: (_, state) {
              opened = state.extra! as ProductFormArgs;
              return ProductFormScreen(args: opened!);
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            subscriptionRepositoryProvider.overrideWithValue(subscription),
            currentBranchProvider.overrideWith(
              (ref) => CurrentBranchNotifier(ref, listenToAuth: false)
                ..selectBranch(branch),
            ),
            menuDataProvider.overrideWith(
              (ref) async => {
                ...catalog,
                'products': [
                  {
                    'id': 6,
                    'name': 'Menu latte',
                    'category_id': 1,
                    'category': {'id': 1, 'name': 'Coffee'},
                    'base_price': '3.50',
                    'is_active': true,
                    'images': [
                      {'url': 'https://example.invalid/latte.jpg'},
                    ],
                    'variants': [
                      {
                        'id': 8,
                        'name': 'Large',
                        'price_delta': '0.75',
                        'recipe_multiplier': '1.250',
                        'is_active': true,
                      },
                    ],
                    'branches': [
                      {
                        'id': 1,
                        'pivot': {'price_override': '4.25'},
                      },
                    ],
                  },
                ],
              },
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.light,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Items'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menu latte'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Product'), findsOneWidget);
      expect(opened!.initialProduct!.basePrice, 3.50);
      expect(opened!.initialProduct!.categoryId, 1);
      expect(
        opened!.initialProduct!.imageUrl,
        'https://example.invalid/latte.jpg',
      );
      expect(opened!.initialProduct!.variants.single.priceDelta, .75);
      expect(opened!.initialProduct!.variants.single.recipeMultiplier, 1.25);
      expect(
        tester
            .widget<TextFormField>(
              find.widgetWithText(TextFormField, 'Base price'),
            )
            .controller!
            .text,
        '3.50',
      );
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Item actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit shared item'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Product'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final withRecipe in [false, true]) {
    testWidgets('saved modifier reopens for editing, recipe $withRecipe', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentBranchProvider.overrideWith(
              (ref) => CurrentBranchNotifier(ref, listenToAuth: false)
                ..selectBranch(branch),
            ),
          ],
          child: MaterialApp(
            home: MenuEditorScreen(
              section: 'Modifiers',
              catalog: {
                ...catalog,
                'ingredients': const [
                  {'id': 7, 'name': 'Oat milk'},
                ],
              },
              initial: {
                'id': 3,
                'name': 'Milk choice',
                'min_select': 0,
                'max_select': 1,
                'is_required': false,
                'is_active': true,
                'products': const [],
                'modifiers': [
                  {
                    'id': 8,
                    'name': 'Oat',
                    'price_delta': '0.45',
                    'is_active': true,
                    'recipe_items': withRecipe
                        ? [
                            {
                              'branch_id': 1,
                              'ingredient_id': 7,
                              'quantity_used': '0.200',
                            },
                            {
                              'branch_id': 2,
                              'ingredient_id': 99,
                              'quantity_used': '0.500',
                            },
                          ]
                        : [],
                  },
                ],
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final name = find.widgetWithText(TextFormField, 'Option name');
      await tester.scrollUntilVisible(
        name,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<TextFormField>(name).initialValue, 'Oat');
      final price = find.widgetWithText(TextFormField, 'Extra price');
      expect(tester.widget<TextFormField>(price).initialValue, '0.45');
      await tester.enterText(name, 'Oat milk');
      if (withRecipe) {
        final ingredient = find.byType(DropdownButtonFormField<int>);
        await tester.scrollUntilVisible(
          ingredient,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Oat milk'), findsWidgets);
        final quantity = find.widgetWithText(
          TextFormField,
          'Quantity in ingredient stock units',
        );
        expect(tester.widget<TextFormField>(quantity).initialValue, '0.200');
        expect(ingredient, findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('editor exposes real choices and rejects empty combo', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentBranchProvider.overrideWith(
            (ref) => CurrentBranchNotifier(ref, listenToAuth: false)
              ..selectBranch(branch),
          ),
        ],
        child: MaterialApp(
          home: MenuEditorScreen(section: 'Combos', catalog: catalog),
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Name'),
      'Morning combo',
    );
    await tester.tap(
      find.widgetWithText(DropdownButtonFormField<int>, 'Category'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coffee').last);
    await tester.pumpAndSettle();
    final saveButton = find.widgetWithText(FilledButton, 'Save');
    expect(saveButton, findsOneWidget);

    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();

    expect(saveButton.hitTestable(), findsOneWidget);

    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Add at least one combo slot.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
