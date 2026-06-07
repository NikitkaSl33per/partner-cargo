import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/status_pill.dart';

class ParcelTimelineScreen extends StatefulWidget {
  const ParcelTimelineScreen({super.key, required this.parcel});

  final Map<String, dynamic> parcel;

  @override
  State<ParcelTimelineScreen> createState() => _ParcelTimelineScreenState();
}

class _ParcelTimelineScreenState extends State<ParcelTimelineScreen> {
  List<dynamic> _events = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService().getTrackingEvents(
        widget.parcel['id'] as int,
      );
      if (mounted) setState(() => _events = List.from(data.reversed));
    } catch (e) {
      if (mounted) setState(() => _error = ApiService.messageFromError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  StatusTone _tone(String? s) => switch (s) {
        'delivered' => StatusTone.success,
        'ready_for_pickup' || 'arrived_at_pickup' || 'arrived_warehouse' =>
          StatusTone.brand,
        'in_transit' || 'out_for_delivery' => StatusTone.info,
        'in_customs' => StatusTone.warning,
        'canceled' => StatusTone.danger,
        _ => StatusTone.neutral,
      };

  Color _color(String? s) => switch (s) {
        'delivered' => AppColors.success,
        'ready_for_pickup' || 'arrived_at_pickup' || 'arrived_warehouse' =>
          AppColors.brand,
        'in_transit' || 'out_for_delivery' => AppColors.info,
        'in_customs' => AppColors.warning,
        'canceled' => AppColors.danger,
        _ => AppColors.inkMuted,
      };

  IconData _icon(String? s) => switch (s) {
        'created' => Icons.fiber_new_rounded,
        'in_transit' => Icons.local_shipping_rounded,
        'in_customs' => Icons.gavel_rounded,
        'arrived_warehouse' => Icons.warehouse_rounded,
        'arrived_at_pickup' => Icons.storefront_rounded,
        'ready_for_pickup' => Icons.inventory_2_rounded,
        'out_for_delivery' => Icons.delivery_dining_rounded,
        'delivered' => Icons.check_circle_rounded,
        'canceled' => Icons.cancel_rounded,
        _ => Icons.help_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;
    final trackingCode = widget.parcel['tracking_code'] as String? ?? '—';
    final currentStatus = widget.parcel['current_status'] as String?;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.trackingHistory,
                style: theme.textTheme.titleMedium),
            Text(
              trackingCode,
              style: theme.textTheme.bodySmall?.copyWith(color: inkMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_rounded),
            tooltip: 'Показать QR',
            onPressed: () => _showQrSheet(trackingCode),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: l10n.refresh,
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView(l10n)
              : RefreshIndicator(
                  color: AppColors.brand,
                  onRefresh: _load,
                  child: ListView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.lg,
                      AppSpacing.xl,
                      AppSpacing.xxxl,
                    ),
                    children: [
                      _statusHero(l10n, currentStatus),
                      const SizedBox(height: AppSpacing.xl),
                      if (_events.isEmpty)
                        _emptyView(l10n, inkMuted)
                      else
                        _timeline(l10n),
                    ],
                  ),
                ),
    );
  }

  void _showQrSheet(String trackingCode) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.sm,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.inkMuted.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            const Text(
              'QR-код посылки',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Покажите воркеру на ПВЗ для выдачи',
              style: TextStyle(
                color: AppColors.inkMuted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            // QR-код
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: QrImageView(
                data: trackingCode,
                version: QrVersions.auto,
                size: 220,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // трек-номер под QR
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.brandSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                trackingCode,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandDark,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // shelf_code banner — показываем если посылка уже на полке
            if ((widget.parcel['shelf_code'] as String?)?.isNotEmpty == true) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.shelves,
                      color: Color(0xFFB45309),
                      size: 22,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ваша посылка на полке',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB45309),
                          ),
                        ),
                        Text(
                          widget.parcel['shelf_code'] as String,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusHero(AppLocalizations l10n, String? status) {
    final color = _color(status);
    final icon = _icon(status);
    final label = l10n.statusLabel(status);
    final lastEvent = _events.isNotEmpty ? _events.last : null;
    final lastTime = lastEvent != null
        ? l10n.formatDate(lastEvent['timestamp'] as String?)
        : null;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withValues(alpha: 0.95), color.withValues(alpha: 0.75)],
      ),
      shadows: [
        BoxShadow(
          color: color.withValues(alpha: 0.28),
          blurRadius: 24,
          offset: const Offset(0, 14),
        ),
      ],
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                if (lastTime != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded,
                          size: 14, color: Colors.white70),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${l10n.lastUpdate}: $lastTime',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeline(AppLocalizations l10n) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        children: List.generate(_events.length, (i) {
          final event = _events[i] as Map<String, dynamic>;
          final isLast = i == _events.length - 1;
          final status = event['status'] as String?;
          final color = _color(status);
          final icon = _icon(status);
          final label = l10n.statusLabel(status);
          final time = l10n.formatDate(event['timestamp'] as String?);
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final line = isDark ? AppColors.borderDark : AppColors.border;

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Icon(icon, size: 16, color: color),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: line,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: isLast ? 0 : AppSpacing.lg,
                      top: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: isLast ? color : null,
                                      fontWeight: isLast
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                              ),
                            ),
                            if (isLast)
                              StatusPill(
                                label: l10n.currentStatus,
                                tone: _tone(status),
                                compact: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          time,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: (60 * i).ms, duration: 280.ms);
        }),
      ),
    );
  }

  Widget _emptyView(AppLocalizations l10n, Color color) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 56, color: color),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.noEvents, style: TextStyle(color: color)),
        ],
      ),
    );
  }

  Widget _errorView(AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 48, color: AppColors.danger),
            const SizedBox(height: AppSpacing.md),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.danger)),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l10n.retry,
              icon: Icons.refresh_rounded,
              onPressed: _load,
              fullWidth: false,
              variant: AppButtonVariant.secondary,
            ),
          ],
        ),
      ),
    );
  }
}
