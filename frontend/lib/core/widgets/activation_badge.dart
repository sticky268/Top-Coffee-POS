import 'package:flutter/material.dart';
import '../l10n/messages.dart';
import 'app_status_badge.dart';

class ActivationBadge extends StatelessWidget {
  const ActivationBadge({super.key, required this.active});
  final bool active;
  @override
  Widget build(BuildContext context) => AppStatusBadge(
        label: context.tr(active ? 'Active' : 'Inactive'),
        icon: active
            ? Icons.check_circle_outline_rounded
            : Icons.pause_circle_outline_rounded,
        tone: active ? AppStatusTone.success : AppStatusTone.neutral,
        compact: true,
      );
}
