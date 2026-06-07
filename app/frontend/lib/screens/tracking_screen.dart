import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/section_header.dart';
import '../widgets/status_pill.dart';
import 'parcel_timeline_screen.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _weightCtrl = TextEditingController();

  List<dynamic> _parcels = [];
  String _searchQuery = '';
  String? _statusFilter; // null = все
  bool _loading = true;
  double? _calcPrice;

  static const double _tariff = 3.0;

  @override
  void initState() {
    super.initState();
    _loadParcels();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParcels() async {
    setState(() => _loading = true);
    try {
      final data = await _api.fetchParcels();
      if (mounted) setState(() => _parcels = data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiService.messageFromError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _calcDeliveryCost() {
    final w = double.tryParse(_weightCtrl.text.replaceAll(',', '.'));
    setState(() => _calcPrice = (w == null || w <= 0) ? null : w * _tariff);
  }

  StatusTone _toneFor(String? status) {
    return switch (status) {
      'delivered' => StatusTone.success,
      'ready_for_pickup' || 'arrived_at_pickup' || 'arrived_warehouse' =>
        StatusTone.brand,
      'in_transit' || 'out_for_delivery' => StatusTone.info,
      'in_customs' => StatusTone.warning,
      'canceled' => StatusTone.danger,
      _ => StatusTone.neutral,
    };
  }

  IconData _iconFor(String? status) {
    return switch (status) {
      'created' => Icons.fiber_new_rounded,
      'in_transit' => Icons.local_shipping_rounded,
      'in_customs' => Icons.gavel_rounded,
      'arrived_warehouse' => Icons.warehouse_rounded,
      'arrived_at_pickup' => Icons.storefront_rounded,
      'ready_for_pickup' => Icons.inventory_2_rounded,
      'out_for_delivery' => Icons.delivery_dining_rounded,
      'delivered' => Icons.check_circle_rounded,
      'canceled' => Icons.cancel_rounded,
      _ => Icons.local_shipping_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    final filtered = _parcels.where((p) {
      final matchSearch = _searchQuery.isEmpty ||
          (p['tracking_code'] ?? '')
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());
      final matchStatus =
          _statusFilter == null || p['current_status'] == _statusFilter;
      return matchSearch && matchStatus;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.brand,
          onRefresh: _loadParcels,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.myParcels,
                        style: theme.textTheme.displayMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.tr('trackingSubtitle'),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: inkMuted),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _searchCtrl,
                        hint: l10n.searchHint,
                        icon: Icons.search_rounded,
                        onChanged: (v) => setState(() => _searchQuery = v),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _filterChips(theme)),

              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: _calcCard(l10n, theme),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xs,
                  AppSpacing.xl,
                  AppSpacing.sm,
                ),
                sliver: SliverToBoxAdapter(
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _showAddParcelDialog,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(l10n.tr('addParcelButton')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.sm,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: l10n.tr('yourParcels'),
                    subtitle: l10n.parcelsCount(filtered.length),
                  ),
                ),
              ),
              if (_loading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filtered.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.xxl,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _emptyView(l10n, inkMuted),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.xxxl * 2,
                  ),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, i) {
                      return _parcelCard(context, l10n, filtered[i])
                          .animate()
                          .fadeIn(delay: (40 * i).ms, duration: 280.ms)
                          .moveY(begin: 8, end: 0);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddParcelDialog() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddParcelSheet(),
    );
    _loadParcels();
  }

  List<({String label, String? value, IconData icon})> _filters(
    AppLocalizations l10n,
  ) =>
      [
        (label: l10n.tr('filterAll'), value: null, icon: Icons.all_inbox_rounded),
        (label: l10n.tr('filterInTransit'), value: 'in_transit', icon: Icons.local_shipping_rounded),
        (label: l10n.tr('filterAtWarehouse'), value: 'arrived_warehouse', icon: Icons.warehouse_rounded),
        (label: l10n.tr('filterReady'), value: 'ready_for_pickup', icon: Icons.inventory_2_rounded),
        (label: l10n.tr('filterDelivered'), value: 'delivered', icon: Icons.check_circle_rounded),
      ];

  Widget _filterChips(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    final filters = _filters(l10n);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          final f = filters[i];
          final active = _statusFilter == f.value;
          return GestureDetector(
            onTap: () => setState(() => _statusFilter = f.value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.brand
                    : theme.brightness == Brightness.dark
                        ? AppColors.surfaceDark
                        : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: active
                      ? AppColors.brand
                      : theme.brightness == Brightness.dark
                          ? AppColors.borderDark
                          : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    f.icon,
                    size: 14,
                    color: active ? Colors.white : AppColors.inkMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    f.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          active ? FontWeight.w600 : FontWeight.w400,
                      color: active ? Colors.white : AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _calcCard(AppLocalizations l10n, ThemeData theme) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.brandSoft,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.calculate_outlined,
                  size: 18,
                  color: AppColors.brandDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.deliveryCostCalc,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Text(
                  '\$$_tariff/кг',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _weightCtrl,
            hint: l10n.weightKg,
            icon: Icons.scale_rounded,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _calcDeliveryCost(),
          ),
          if (_calcPrice != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.payments_outlined,
                    color: Color(0xFF0F8043),
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Итого: ${_calcPrice!.toStringAsFixed(2)} USD',
                    style: const TextStyle(
                      color: Color(0xFF0F8043),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _parcelCard(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, dynamic> p,
  ) {
    final status = p['current_status'] as String?;
    final tone = _toneFor(status);
    final icon = _iconFor(status);
    final label = l10n.statusLabel(status);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    final accent = switch (tone) {
      StatusTone.success => AppColors.success,
      StatusTone.brand => AppColors.brand,
      StatusTone.info => AppColors.info,
      StatusTone.warning => AppColors.warning,
      StatusTone.danger => AppColors.danger,
      StatusTone.neutral => inkMuted,
    };

    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ParcelTimelineScreen(parcel: p)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p['tracking_code'] ?? '—',
                  style: theme.textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                StatusPill(label: label, tone: tone, compact: true),
                if (p['phone'] != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${p['phone']}',
                    style: theme.textTheme.bodySmall?.copyWith(color: inkMuted),
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: inkMuted),
        ],
      ),
    );
  }

  Widget _emptyView(AppLocalizations l10n, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.inbox_outlined, size: 36, color: color),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.noParcels,
            style: TextStyle(color: color, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _AddParcelSheet extends StatefulWidget {
  const _AddParcelSheet();

  @override
  State<_AddParcelSheet> createState() => _AddParcelSheetState();
}

class _AddParcelSheetState extends State<_AddParcelSheet> {
  final _ctrl = TextEditingController();
  final _api = ApiService();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _ctrl.text.trim();
    if (code.isEmpty) {
      setState(() => _error = AppLocalizations.of(context).tr('enterTrackEmpty'));
      return;
    }
    try {
      await _api.claimParcel(code);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = ApiService.messageFromError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.inkMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            Text(l10n.tr('addParcelButton'),
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.tr('addParcelSubtitle'),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _ctrl,
              hint: l10n.tr('enterTrackHint'),
              icon: Icons.qr_code_rounded,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_error!,
                  style: const TextStyle(
                    color: AppColors.danger, fontSize: 13)),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              onPressed: _submit,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.tr('attachParcelButton')),
            ),
          ],
        ),
      ),
    );
  }
}
