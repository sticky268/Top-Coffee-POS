import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:top_coffee_pos/core/l10n/language.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:top_coffee_pos/core/network/api_client.dart';
import 'package:top_coffee_pos/core/offline/local_store.dart';
import 'package:top_coffee_pos/core/routing/app_router.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';
import 'package:top_coffee_pos/features/auth/application/auth_controller.dart';
import 'package:top_coffee_pos/features/auth/data/auth_repository.dart';
import 'package:top_coffee_pos/features/auth/domain/auth_models.dart';

import '../support/memory_local_store.dart';
import 'ui_polish_test.dart' show savePreview;

class _Auth extends Mock implements AuthRepository {}

// Exercise real destinations under a simulated outage, without a shop session.
// Routes that require an existing model in state.extra need separate fixtures.
const _paths = [
  '/home',
  '/audit-log',
  '/operations',
  '/orders/1/financials',
  '/pending-orders',
  '/orders',
  '/orders/1',
  '/orders/1/edit',
  '/pos',
  '/pos/select-table',
  '/pos/open-order/1',
  '/tables',
  '/staff',
  '/staff/add',
  '/staff/1',
  '/branches',
  '/branches/add',
  '/branches/1',
  '/customers',
  '/customers/add',
  '/customers/1',
  '/loyalty',
  '/manage-menu',
  '/products',
  '/products/categories',
  '/inventory',
  '/inventory/add',
  '/suppliers',
  '/purchases',
  '/purchases/new',
  '/reports',
  '/settings',
  '/settings/home-layout',
  '/settings/receipt',
  '/settings/about',
  '/settings/subscription',
  '/expenses',
  '/expenses/add',
  '/drawer-activity',
  '/print-queue',
];

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'assets/fonts/Inter.ttf'),
      ('TopCoffeeReceiptKhmer', 'assets/fonts/NotoSansKhmerUI-Regular.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      await (FontLoader(font.$1)..addFont(rootBundle.load(font.$2))).load();
    }
  });
  for (final language in ['en', 'km']) {
    for (final width in [360.0, 1024.0]) {
      testWidgets('$language offline destinations at width $width',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        final auth = _Auth();
        when(() => auth.hasStoredToken()).thenAnswer((_) async => true);
        when(() => auth.getCurrentUser())
            .thenAnswer((_) async => const AuthenticatedUser(
                  id: 1,
                  name: 'សុខា Manager',
                  email: 'layout@example.invalid',
                  roles: ['admin'],
                  permissions: [
                    'branches.manage',
                    'users.manage',
                    'products.manage',
                    'orders.create',
                    'orders.view',
                    'orders.edit',
                    'orders.refund',
                    'orders.cancel',
                    'inventory.view',
                    'inventory.adjust',
                    'inventory.manage',
                    'reports.view',
                    'audit.view',
                    'expenses.manage',
                    'tables.manage',
                    'customers.manage',
                    'loyalty.manage',
                    'settings.manage',
                  ],
                  branches: [
                    BranchSummary(
                        id: 1,
                        name: 'កាហ្វេ Riverside Main Branch',
                        code: 'PP-01')
                  ],
                ));
        final api = ApiClient();
        var tablesOnline = false;
        api.dio.interceptors
          ..clear()
          ..add(InterceptorsWrapper(
            onRequest: (options, handler) {
              if (tablesOnline && options.path == '/tables') {
                handler.resolve(Response(requestOptions: options, data: {
                  'data': [
                    for (var i = 1; i <= 5; i++)
                      {
                        'id': i,
                        'name': 'តុ $i Riverside',
                        'capacity': 4,
                        'status': 'available',
                        'section': 'Outdoor garden terrace',
                        'shape': 'rectangle'
                      },
                  ],
                }));
                return;
              }
              handler.reject(DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ));
            },
          ));
        final container = ProviderContainer(overrides: [
          initialLanguageProvider.overrideWithValue(Locale(language)),
          authRepositoryProvider.overrideWithValue(auth),
          apiClientProvider.overrideWithValue(api),
          localStoreProvider.overrideWithValue(MemoryLocalStore()),
        ]);
        addTearDown(container.dispose);
        addTearDown(() => api.dio.close(force: true));
        await container.read(authControllerProvider.notifier).initialization;
        final router = container.read(appRouterProvider);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final preview = GlobalKey();
        await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            locale: Locale(language),
            supportedLocales: supportedLanguages,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme:
                width < 600 ? CoffeeStudioTheme.dark : CoffeeStudioTheme.light,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(width < 600 ? 2 : 1)),
              child: RepaintBoundary(key: preview, child: child!),
            ),
          ),
        ));
        for (final path in _paths) {
          router.go(path);
          for (var frame = 0; frame < 6; frame++) {
            await tester.pump(const Duration(milliseconds: 200));
            expect(tester.takeException(), isNull, reason: path);
          }
          expect(router.routerDelegate.currentConfiguration.uri.path,
              path == '/settings/home-layout' ? '/settings' : path);
          expect(router.routerDelegate.currentConfiguration.error, isNull,
              reason: path);
          if (language == 'km') {
            expect(find.text('No internet connection'), findsNothing,
                reason: path);
          }
          if (path == '/tables') {
            tablesOnline = true;
            await tester.tap(
                find.text(language == 'en' ? 'Try Again' : 'ព្យាយាមម្ដងទៀត'));
            await tester.pumpAndSettle();
            expect(find.text('តុ 1 Riverside'), findsOneWidget);
            expect(find.text(language == 'km' ? 'ទំនេរ' : 'Available'),
                findsWidgets);
            expect(tester.takeException(), isNull);
            await savePreview(tester, preview,
                '${language == 'en' ? '' : 'km-'}tables-recovered-${width.toInt()}');
            tablesOnline = false;
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
      });
    }
  }
}
