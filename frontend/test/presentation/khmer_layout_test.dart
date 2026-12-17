import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/theme/app_theme.dart';
import 'package:top_coffee_pos/core/theme/coffee_studio_theme.dart';
import 'package:top_coffee_pos/core/widgets/app_buttons.dart' as pos;
import 'package:top_coffee_pos/features/pos/domain/pos_models.dart';
import 'package:top_coffee_pos/features/pos/presentation/widgets/product_grid.dart';

import 'ui_polish_test.dart' show savePreview;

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

  const item = PosProduct(
    id: 1,
    name: 'កាហ្វេទឹកដោះគោ Latte',
    sku: null,
    description: null,
    category: null,
    price: 3.5,
    variants: [],
  );
  for (final studio in [false, true]) {
    for (final dark in [false, true]) {
      for (final size in [const Size(360, 800), const Size(800, 1024)]) {
        testWidgets('Khmer product and riel $size studio=$studio dark=$dark',
            (tester) async {
          final theme = studio
              ? (dark ? CoffeeStudioTheme.dark : CoffeeStudioTheme.light)
              : (dark ? AppTheme.dark : AppTheme.light);
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final key = GlobalKey();
          var selected = 0;
          await tester.pumpWidget(ProviderScope(
              child: MaterialApp(
            theme: theme,
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(2),
              ),
              child: RepaintBoundary(
                key: key,
                child: Scaffold(
                  body: Column(children: [
                    pos.OutlinedButton(
                        onPressed: () {}, child: const Text('20,000៛')),
                    Expanded(
                        child: ProductGrid(
                      products: const [item],
                      crossAxisCount: 2,
                      onProductSelected: (_) => selected++,
                    )),
                  ]),
                ),
              ),
            ),
          )));
          await tester.pumpAndSettle();
          for (final label in [item.name, '20,000៛']) {
            final text = tester.widget<RichText>(find.descendant(
              of: find.text(label),
              matching: find.byType(RichText),
            ));
            expect(text.text.style?.fontFamilyFallback,
                contains('TopCoffeeReceiptKhmer'));
          }
          expect(tester.takeException(), isNull);
          if (size.width == 360 && studio && !dark) {
            await savePreview(tester, key, 'khmer-product-360');
          }
          await tester.tap(find.text(item.name));
          expect(selected, 1);
        });
      }
    }
  }
}
