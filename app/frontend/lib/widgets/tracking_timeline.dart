import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/tokens.dart';

class TrackingTimeline extends StatelessWidget {
  const TrackingTimeline({super.key, required this.events});

  final List<dynamic> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;
    final line = isDark ? AppColors.borderDark : AppColors.border;
    final l10n = AppLocalizations.of(context);

    if (events.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'Этапы пока не добавлены',
          style: theme.textTheme.bodyMedium?.copyWith(color: inkMuted),
        ),
      );
    }

    return Column(
      children: List.generate(events.length, (i) {
        final event = events[i] as Map<String, dynamic>;
        final isFirst = i == 0;
        final isLast = i == events.length - 1;
        final statusKey = (event['status'] as String?)?.toLowerCase();
        final iconData = _iconFor(statusKey);
        final color = isFirst ? AppColors.brand : AppColors.success;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Icon(iconData, size: 14, color: color),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(width: 2, color: line),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.statusLabel(statusKey),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTimestamp(event['timestamp']),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  String _formatTimestamp(dynamic ts) {
    if (ts == null) return '';
    final s = ts.toString();
    if (s.contains('T')) {
      final parts = s.split('T');
      return '${parts[0]} • ${parts[1].split('.').first}';
    }
    return s;
  }

  IconData _iconFor(String? status) {
    return switch (status) {
      'created' => Icons.fiber_new_rounded,
      'in_transit' => Icons.flight_takeoff_rounded,
      'in_customs' => Icons.gavel_rounded,
      'arrived_warehouse' => Icons.warehouse_rounded,
      'arrived_at_pickup' => Icons.storefront_rounded,
      'ready_for_pickup' => Icons.inventory_2_rounded,
      'out_for_delivery' => Icons.delivery_dining_rounded,
      'delivered' => Icons.check_rounded,
      'canceled' => Icons.close_rounded,
      _ => Icons.circle,
    };
  }
}
