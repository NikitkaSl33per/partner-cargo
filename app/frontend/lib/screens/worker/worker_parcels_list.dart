import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/status_pill.dart';

class WorkerParcelsList extends StatefulWidget {
  const WorkerParcelsList({super.key});

  @override
  State<WorkerParcelsList> createState() => _WorkerParcelsListState();
}

class _WorkerParcelsListState extends State<WorkerParcelsList>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final TextEditingController _searchCtrl = TextEditingController();
  List<dynamic> _all = [];
  List<dynamic> _arrivals = [];
  bool _loading = true;
  String _search = '';
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService().workerListParcels(),
        ApiService().workerArrivals(),
        ApiService().workerStats(),
      ]);
      if (mounted) {
        setState(() {
          _all = results[0] as List;
          _arrivals = results[1] as List;
          _stats = results[2] as Map<String, dynamic>;
        });
      }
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

  List<dynamic> _filtered(List<dynamic> src) {
    if (_search.isEmpty) return src;
    final q = _search.toLowerCase();
    return src.where((p) {
      final code = (p['tracking_code'] ?? '').toString().toLowerCase();
      final phone = (p['phone'] ?? '').toString().toLowerCase();
      final shelf = (p['shelf_code'] ?? '').toString().toLowerCase();
      return code.contains(q) || phone.contains(q) || shelf.contains(q);
    }).toList();
  }

  StatusTone _toneFor(String? s) => switch (s) {
        'delivered' => StatusTone.success,
        'ready_for_pickup' || 'arrived_at_pickup' || 'arrived_warehouse' =>
          StatusTone.brand,
        'in_transit' || 'out_for_delivery' => StatusTone.info,
        'in_customs' => StatusTone.warning,
        'canceled' => StatusTone.danger,
        _ => StatusTone.neutral,
      };

  String _statusRu(String? s) => switch (s) {
        'created' => 'Создана',
        'in_transit' => 'В пути',
        'in_customs' => 'Таможня',
        'arrived_warehouse' => 'На складе',
        'arrived_at_pickup' => 'В пункте',
        'ready_for_pickup' => 'К выдаче',
        'out_for_delivery' => 'Доставка',
        'delivered' => 'Выдана',
        'canceled' => 'Отменена',
        _ => s ?? '—',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Посылки в пункте'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ApiService.logout(context),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.surfaceAltDark
                    : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: inkMuted,
                labelStyle: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
                tabs: [
                  Tab(text: 'Все · ${_all.length}'),
                  Tab(text: 'Без полки · ${_arrivals.length}'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (_stats != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _statTile(
                      Icons.inventory_2_rounded,
                      'Размещено',
                      '${_stats!['placed_today']}',
                      AppColors.success,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _statTile(
                      Icons.handshake_rounded,
                      'Выдано',
                      '${_stats!['issued_today']}',
                      AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: AppTextField(
              controller: _searchCtrl,
              hint: 'Поиск: трек, телефон или полка',
              icon: Icons.search_rounded,
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _list(_filtered(_all)),
                      _list(_filtered(_arrivals),
                          emptyMsg: 'Все посылки размещены'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statTile(IconData icon, String label, String value, Color color) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: color,
                ),
              ),
              Text(label,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.inkMuted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _list(List<dynamic> items, {String? emptyMsg}) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: AppColors.inkMuted),
            const SizedBox(height: AppSpacing.md),
            Text(
              emptyMsg ?? 'Посылок нет',
              style: const TextStyle(color: AppColors.inkMuted, fontSize: 15),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.brand,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxxl * 2,
        ),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (ctx, i) => _parcelCard(items[i]),
      ),
    );
  }

  Widget _parcelCard(Map<String, dynamic> p) {
    final shelf = p['shelf_code'] as String?;
    final hasShelf = shelf != null && shelf.isNotEmpty;
    final status = p['current_status'] as String?;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasShelf ? Icons.shelves : Icons.hourglass_top_rounded,
                color: hasShelf ? AppColors.success : AppColors.warning,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  p['tracking_code'] ?? '—',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: _statusRu(status),
                tone: _toneFor(status),
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (p['phone'] != null) _detail(Icons.phone_outlined, p['phone']),
          if (p['weight'] != null)
            _detail(Icons.scale_rounded, '${p['weight']} кг'),
          if (hasShelf)
            _detail(Icons.shelves, 'Полка $shelf', color: AppColors.success)
          else if (status != 'delivered')
            _detail(
              Icons.warning_amber_rounded,
              'Не размещена',
              color: AppColors.warning,
            ),
        ],
      ),
    );
  }

  Widget _detail(IconData icon, String text, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color ?? AppColors.inkMuted),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: color ?? AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
