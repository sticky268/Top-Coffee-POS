import 'package:flutter/widgets.dart';
import 'catalog.dart';

extension InterfaceLanguage on BuildContext {
  String countLabel(int count, String singular, String plural) =>
      tr(count == 1 ? singular : plural).replaceAll('{count}', '$count');

  String itemCountLabel(int count) => tr(count == 1 ? '{count} item' : '{count} items')
      .replaceAll('{count}', '$count');

  /// Only pass app-owned copy. Never translate product names or API values.
  String tr(String english) =>
      Localizations.maybeLocaleOf(this)?.languageCode == 'km'
          ? messages[english] ?? english
          : english;
}
