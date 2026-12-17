import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const supportedLanguages = [Locale('en'), Locale('km')];
const languageKey = 'device.language';

Future<Locale> loadLanguage() async {
  try {
    final code = (await SharedPreferences.getInstance()).getString(languageKey);
    if (code == 'km') return supportedLanguages.last;
  } catch (_) {
    // Preference failures must not block checkout.
  }
  return supportedLanguages.first;
}

final initialLanguageProvider = Provider((ref) => supportedLanguages.first);
final languageProvider =
    StateProvider<Locale>((ref) => ref.watch(initialLanguageProvider));
final _saving = StateProvider<bool>((ref) => false);

class LanguageCard extends ConsumerWidget {
  const LanguageCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(languageProvider);
    final khmer = locale.languageCode == 'km';
    final saving = ref.watch(_saving);
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(khmer ? 'ភាសា' : 'Language',
                    style: Theme.of(context).textTheme.titleLarge),
                Text(khmer
                    ? 'រក្សាទុកលើឧបករណ៍នេះសម្រាប់បុគ្គលិកទាំងអស់។'
                    : 'Applies to everyone on this device.'),
                Wrap(spacing: 12, children: [
                  for (final choice in supportedLanguages)
                    ChoiceChip(
                      key: ValueKey('language-${choice.languageCode}'),
                      label: Text(
                          choice.languageCode == 'km' ? 'ខ្មែរ' : 'English'),
                      selected: locale == choice,
                      onSelected: saving
                          ? null
                          : (selected) async {
                              if (!selected) return;
                              final container = ProviderScope.containerOf(
                                  context,
                                  listen: false);
                              final busy = container.read(_saving.notifier);
                              final language =
                                  container.read(languageProvider.notifier);
                              busy.state = true;
                              try {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                if (!await prefs.setString(
                                    languageKey, choice.languageCode)) {
                                  throw StateError('Language not saved');
                                }
                                if (language.mounted) language.state = choice;
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                      content: Text(khmer
                                          ? 'មិនអាចរក្សាទុកភាសាបានទេ។ សូមព្យាយាមម្ដងទៀត។'
                                          : 'Could not save language. Please try again.')));
                                }
                              } finally {
                                if (busy.mounted) busy.state = false;
                              }
                            },
                    ),
                ]),
              ],
            )));
  }
}
