import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr('About'))),
      body: PageContent(
        maxWidth: 800,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const Icon(Icons.local_cafe, size: 72),
            const SizedBox(height: 16),
            Text(
              'TOP COFFEE POS',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('Coffee Shop Sales Management System'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(context.tr('Version')),
                    trailing: const Text('0.1.0+1'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.coffee_outlined),
                    title: Text(context.tr('Application')),
                    trailing: const Text('Top Coffee POS'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
