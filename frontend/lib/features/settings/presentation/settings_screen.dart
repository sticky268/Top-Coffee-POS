import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/coffee_studio_theme.dart';

import '../../../core/widgets/page_content.dart';
import 'package:go_router/go_router.dart';
import 'appearance_settings_card.dart';
import '../../../core/l10n/language.dart';
import 'manager_pin_settings_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final compact = MediaQuery.sizeOf(context).width < 600 &&
        MediaQuery.textScalerOf(context).scale(16) >= 24;
    void panel(String title, Widget content) {
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(
                appBar: PageAppBar(title: Text(title)),
                body: PageContent(
                    maxWidth: 840,
                    child: ListView(
                        padding: const EdgeInsets.all(24),
                        children: [content])),
              )));
    }

    Widget tile(String title, String subtitle, IconData icon, int index,
            VoidCallback onTap) =>
        Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(
                    horizontal: compact ? 12 : 22, vertical: 14),
                leading: compact
                    ? null
                    : Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color:
                                CoffeeStudioTheme.accentSurface(context, index),
                            borderRadius: BorderRadius.circular(12)),
                        child: Icon(icon)),
                title:
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                subtitle: Text(context.tr(subtitle)),
                trailing: const Icon(Icons.chevron_right),
                onTap: onTap,
              ),
            ));
    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr('Settings'))),
      body: PageContent(
          maxWidth: 1040,
          child:
              ListView(padding: EdgeInsets.all(compact ? 12 : 28), children: [
            Text(context.tr('Settings'),
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(context.tr('Manage your workspace and preferences.')),
            const SizedBox(height: 28),
            const LanguageCard(),
            const SizedBox(height: 14),
            tile(
                context.tr('Appearance'),
                'Light, dark, or device setting',
                Icons.light_mode_outlined,
                2,
                () => panel(
                    context.tr('Appearance'), const AppearanceSettingsCard())),
            tile(
                context.tr('Receipt Settings'),
                'Receipt preview, font, paper and printer',
                Icons.receipt_long_outlined,
                0,
                () => context.push('/settings/receipt')),
            if (auth is AuthAuthenticated && auth.user.canApproveCheckout)
              tile(
                  context.tr('Manager PIN'),
                  'Manage checkout approval credentials',
                  Icons.lock_outline,
                  1,
                  () => panel(
                      context.tr('Manager PIN'),
                      ManagerPinSettingsCard(
                          key: ValueKey(auth.user.id), userId: auth.user.id))),
            tile(
                context.tr('Subscription'),
                'Plan details and usage',
                Icons.workspace_premium_outlined,
                3,
                () => context.push('/settings/subscription')),
            tile(context.tr('About'), 'App information', Icons.info_outline, 2,
                () => context.push('/settings/about')),
          ])),
    );
  }
}
