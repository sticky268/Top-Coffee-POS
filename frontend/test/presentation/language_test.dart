import 'package:top_coffee_pos/features/reports/presentation/report_overview_widgets.dart';
import 'package:top_coffee_pos/core/widgets/activation_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:top_coffee_pos/core/l10n/language.dart';
import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/l10n/catalog.dart';

void main() {
  testWidgets(
      'Khmer period controls keep filter codes and branch names at large text',
      (tester) async {
    String? selected;
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('km'),
      supportedLocales: supportedLanguages,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!),
      home: Scaffold(
          body: SingleChildScrollView(
              child: Column(children: [
        const ActivationBadge(active: false),
        ReportHeader(
            meta: const {
              'date_from': '2026-12-01',
              'date_to': '2026-12-16',
              'cashier_name': 'Cash',
              'category_name': 'Card'
            },
            scope: 'CI Branch',
            filterLabel: 'តម្រង',
            onChangeFilters: () {},
            onPeriodChanged: (value) => selected = value),
      ]))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('អសកម្ម'), findsOneWidget);
    expect(find.textContaining('Cash · ប្រភេទ: Card'), findsWidgets);
    await tester.ensureVisible(find.text('ខែនេះ'));
    await tester.tap(find.text('ខែនេះ'));
    expect(selected, 'this_month');
    expect(tester.takeException(), isNull);
  });
  testWidgets('device language persists across app restarts', (tester) async {
    SharedPreferences.setMockInitialValues({languageKey: 'unknown'});
    Future<void> start() async {
      final initial = await loadLanguage();
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [initialLanguageProvider.overrideWithValue(initial)],
        child: Consumer(
            builder: (context, ref, _) => MaterialApp(
                  locale: ref.watch(languageProvider),
                  supportedLocales: supportedLanguages,
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  home: Builder(
                      builder: (context) => Scaffold(
                            appBar: AppBar(title: Text(context.tr('Settings'))),
                            body: const LanguageCard(),
                          )),
                )),
      ));
      await tester.pumpAndSettle();
    }

    await start();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('ខ្មែរ'));
    await tester.pumpAndSettle();
    expect(find.text('ការកំណត់'), findsOneWidget);
    await start();
    expect(find.text('ការកំណត់'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(await loadLanguage(), const Locale('en'));
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('item counts use the active language and preserve the count',
      (tester) async {
    for (final language in ['en', 'km']) {
      await tester.pumpWidget(MaterialApp(
        locale: Locale(language),
        supportedLocales: supportedLanguages,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
            builder: (context) => Text(
                  '${context.itemCountLabel(1)} / ${context.itemCountLabel(12)}',
                )),
      ));
      await tester.pumpAndSettle();
      expect(
          find.text(language == 'km' ? '1 មុខ / 12 មុខ' : '1 item / 12 items'),
          findsOneWidget);
    }
  });

  test('Khmer messages preserve substitution tokens', () {
    final token = RegExp(r'\{\w+\}');
    for (final entry in messages.entries) {
      expect(entry.value, matches(RegExp(r'[ក-អ]')), reason: entry.key);
      expect(token.allMatches(entry.value).map((m) => m[0]),
          token.allMatches(entry.key).map((m) => m[0]),
          reason: entry.key);
    }
  });
}
