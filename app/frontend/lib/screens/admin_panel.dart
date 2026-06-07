// ignore_for_file: use_build_context_synchronously
import 'package:flutter/material.dart';

import '../models/news_model.dart';
import '../services/api_service.dart';
import '../theme/tokens.dart';
import 'shelf_qr_screen.dart';


class AdminPanel extends StatelessWidget {
  const AdminPanel({super.key});

  static const _tabs = [
    Tab(icon: Icon(Icons.dashboard_outlined), text: 'Дашборд'),
    Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Посылки'),
    Tab(icon: Icon(Icons.flight_takeoff_outlined), text: 'Рейсы'),
    Tab(icon: Icon(Icons.people_outline), text: 'Клиенты'),
    Tab(icon: Icon(Icons.badge_outlined), text: 'Сотрудники'),
    Tab(icon: Icon(Icons.location_on_outlined), text: 'Пункты'),
    Tab(icon: Icon(Icons.newspaper_outlined), text: 'Новости'),
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Partner Cargo — Admin'),
          centerTitle: false,
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: _tabs,
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.qr_code_2_rounded),
              tooltip: 'Генератор QR-кодов полок',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ShelfQrScreen()),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Выйти',
              onPressed: () async {
                await ApiService.logout(context);
              },
            ),
          ],
        ),
        body: const TabBarView(
          children: [
            DashboardTab(),
            ParcelsTab(),
            ShipmentsTab(),
            UsersTab(),
            WorkersTab(),
            PickupPointsTab(),
            NewsTab(),
          ],
        ),
      ),
    );
  }
}


class _TabShell extends StatelessWidget {
  const _TabShell({required this.child, this.onRefresh});
  final Widget child;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: child,
    );
    if (onRefresh != null) {
      return RefreshIndicator(onRefresh: onRefresh!, child: body);
    }
    return body;
  }
}

Widget _loadingCenter() =>
    const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()));

Widget _errorWidget(String msg, VoidCallback retry) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(msg, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: retry, child: const Text('Повторить')),
        ]),
      ),
    );

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(children: [
          CircleAvatar(backgroundColor: color.withValues(alpha: .12), child: Icon(icon, color: color)),
          const SizedBox(width: AppSpacing.md),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          ]),
        ]),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final String? status;

  static const _labels = {
    'created': 'Создана',
    'in_transit': 'В пути',
    'in_customs': 'Таможня',
    'arrived_warehouse': 'На складе',
    'arrived_at_pickup': 'В пункте',
    'ready_for_pickup': 'К выдаче',
    'out_for_delivery': 'Доставка',
    'delivered': 'Выдана',
    'canceled': 'Отменена',
  };
  static const _colors = {
    'created': Colors.blueGrey,
    'in_transit': Colors.blue,
    'in_customs': Colors.orange,
    'arrived_warehouse': Colors.teal,
    'arrived_at_pickup': Colors.indigo,
    'ready_for_pickup': Colors.green,
    'out_for_delivery': Colors.cyan,
    'delivered': Color(0xFF22C55E),
    'canceled': Colors.red,
  };

  @override
  Widget build(BuildContext context) {
    final s = status ?? 'created';
    final color = _colors[s] ?? Colors.grey;
    return Chip(
      label: Text(_labels[s] ?? s, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      backgroundColor: color.withValues(alpha: .1),
      side: BorderSide(color: color.withValues(alpha: .3)),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
    );
  }
}


class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});
  @override
  State<DashboardTab> createState() => DashboardTabState();
}

class DashboardTabState extends State<DashboardTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Map<String, dynamic>? _stats;
  List<dynamic> _activity = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.adminGetStats(),
        ApiService.adminGetActivity(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, dynamic>;
        _activity = results[1] as List<dynamic>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return _loadingCenter();
    if (_error != null) return _errorWidget(_error!, _load);

    final s = _stats!;
    final statCards = [
      _StatCard(label: 'Всего посылок', value: '${s['total_parcels'] ?? 0}', icon: Icons.inventory_2_outlined, color: AppColors.brand),
      _StatCard(label: 'К выдаче', value: '${s['ready_for_pickup'] ?? 0}', icon: Icons.inbox_outlined, color: Colors.orange),
      _StatCard(label: 'Выдано', value: '${s['delivered'] ?? 0}', icon: Icons.check_circle_outline, color: const Color(0xFF22C55E)),
      _StatCard(label: 'Сотрудников', value: '${s['total_workers'] ?? 0}', icon: Icons.badge_outlined, color: Colors.blue),
      _StatCard(label: 'Пунктов выдачи', value: '${s['total_pickup_points'] ?? 0}', icon: Icons.location_on_outlined, color: Colors.purple),
    ];

    return _TabShell(
      onRefresh: _load,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Статистика', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: AppSpacing.md),
        Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.md, children: [
          for (final c in statCards) SizedBox(width: 220, child: c),
        ]),
        const SizedBox(height: AppSpacing.xl),
        Text('Последние события', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: AppSpacing.md),
        if (_activity.isEmpty)
          const Text('Событий ещё нет', style: TextStyle(color: Colors.grey))
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _activity.length > 15 ? 15 : _activity.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final item = _activity[i] as Map<String, dynamic>;
                final ts = item['timestamp'] as String? ?? '';
                final date = ts.length >= 10 ? ts.substring(0, 16).replaceAll('T', ' ') : ts;
                return ListTile(
                  dense: true,
                  leading: _StatusChip(item['status'] as String?),
                  title: Text(item['tracking_code'] as String? ?? '—', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600)),
                  subtitle: Text(item['pickup_point'] as String? ?? item['phone'] as String? ?? ''),
                  trailing: Text(date, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                );
              },
            ),
          ),
      ]),
    );
  }
}


const _parcelStatuses = [
  'created', 'in_transit', 'in_customs', 'arrived_warehouse',
  'arrived_at_pickup', 'ready_for_pickup', 'out_for_delivery', 'delivered', 'canceled',
];

const _statusLabels = {
  'created': 'Создана', 'in_transit': 'В пути', 'in_customs': 'Таможня',
  'arrived_warehouse': 'На складе', 'arrived_at_pickup': 'В пункте',
  'ready_for_pickup': 'К выдаче', 'out_for_delivery': 'Доставка',
  'delivered': 'Выдана', 'canceled': 'Отменена',
};

class ParcelsTab extends StatefulWidget {
  const ParcelsTab({super.key});
  @override
  State<ParcelsTab> createState() => ParcelsTabState();
}

class ParcelsTabState extends State<ParcelsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<dynamic> _parcels = [];
  List<dynamic> _points = [];
  bool _loading = true;
  String? _error;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _searchCtrl.addListener(() => _search(_searchCtrl.text));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({String? q}) async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.adminGetParcels(q: q),
        ApiService().listPickupPoints(),
      ]);
      if (!mounted) return;
      setState(() {
        _parcels = results[0];
        _points = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  void _search(String q) {
    _load(q: q.isEmpty ? null : q);
  }

  Future<void> _showCreateDialog() async {
    final trackCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final weightCtrl = TextEditingController();
    int? selectedPoint;
    String? err;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Новая посылка'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: trackCtrl, decoration: const InputDecoration(labelText: 'Трек-код *')),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Телефон')),
            const SizedBox(height: 8),
            TextField(controller: weightCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Вес (кг)')),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: selectedPoint,
              decoration: const InputDecoration(labelText: 'Пункт выдачи'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Не выбран')),
                ..._points.map((p) => DropdownMenuItem<int>(
                  value: p['id'] as int,
                  child: Text(p['name'] as String? ?? ''),
                )),
              ],
              onChanged: (v) => setSt(() => selectedPoint = v),
            ),
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () async {
              final code = trackCtrl.text.trim();
              if (code.isEmpty) { setSt(() => err = 'Укажите трек-код'); return; }
              final rawWeight = weightCtrl.text.trim().replaceAll(',', '.');
              double? parsedWeight;
              if (rawWeight.isNotEmpty) {
                parsedWeight = double.tryParse(rawWeight);
                if (parsedWeight == null) {
                  setSt(() => err = 'Вес должен быть числом');
                  return;
                }
              }
              try {
                await ApiService().createParcel(
                  code,
                  phoneCtrl.text.trim(),
                  selectedPoint,
                  '',
                  weight: parsedWeight,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() => err = ApiService.messageFromError(e));
              }
            },
            child: const Text('Создать'),
          ),
        ],
      )),
    );
  }

  Future<void> _showStatusDialog(Map<String, dynamic> parcel) async {
    final initial = parcel['current_status'] as String? ?? 'created';
    await showDialog(
      context: context,
      builder: (ctx) {
        String selected = initial;
        return StatefulBuilder(
          builder: (ctx, setSt) => AlertDialog(
            title: Text('Статус: ${parcel['tracking_code']}'),
            content: SizedBox(
              width: 280,
              child: RadioGroup<String>(
                groupValue: selected,
                onChanged: (v) => setSt(() => selected = v ?? selected),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final s in _parcelStatuses)
                    RadioListTile<String>(
                      dense: true,
                      value: s,
                      title: Text(_statusLabels[s] ?? s),
                    ),
                ]),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
              FilledButton(
                onPressed: () async {
                  if (selected == initial) { Navigator.pop(ctx); return; }
                  try {
                    await ApiService.adminUpdateParcelStatus(parcel['id'] as int, selected);
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load(q: _searchCtrl.text.isEmpty ? null : _searchCtrl.text);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(e))));
                    }
                  }
                },
                child: const Text('Применить'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showEditDialog(Map<String, dynamic> parcel) async {
    final trackCtrl = TextEditingController(text: parcel['tracking_code'] as String? ?? '');
    final phoneCtrl = TextEditingController(text: parcel['phone'] as String? ?? '');
    final warehouseCtrl = TextEditingController(text: parcel['warehouse'] as String? ?? '');
    final noteCtrl = TextEditingController(text: parcel['note'] as String? ?? '');
    final weightCtrl = TextEditingController(
        text: parcel['weight'] != null ? parcel['weight'].toString() : '');
    int? selectedPoint = parcel['pickup_point_id'] as int?;
    String selectedStatus = parcel['current_status'] as String? ?? 'created';
    String? err;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: Text('Редактирование: ${parcel['tracking_code']}'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: trackCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Трек-код *')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Телефон')),
              const SizedBox(height: 8),
              TextField(controller: warehouseCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Склад')),
              const SizedBox(height: 8),
              TextField(controller: noteCtrl, enabled: !submitting, maxLines: 2, decoration: const InputDecoration(labelText: 'Примечание')),
              const SizedBox(height: 8),
              TextField(controller: weightCtrl, enabled: !submitting, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Вес (кг)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: selectedPoint,
                decoration: const InputDecoration(labelText: 'Пункт выдачи'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Не выбран')),
                  ..._points.map((p) => DropdownMenuItem<int?>(
                    value: p['id'] as int,
                    child: Text(p['name'] as String? ?? ''),
                  )),
                ],
                onChanged: submitting ? null : (v) => setSt(() => selectedPoint = v),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedStatus,
                decoration: const InputDecoration(labelText: 'Статус'),
                items: _parcelStatuses.map((s) => DropdownMenuItem(value: s, child: Text(_statusLabels[s] ?? s))).toList(),
                onChanged: submitting ? null : (v) => setSt(() => selectedStatus = v ?? selectedStatus),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: submitting ? null : () async {
              final code = trackCtrl.text.trim();
              if (code.isEmpty) { setSt(() => err = 'Укажите трек-код'); return; }
              final rawWeight = weightCtrl.text.trim().replaceAll(',', '.');
              double? parsedWeight;
              if (rawWeight.isNotEmpty) {
                parsedWeight = double.tryParse(rawWeight);
                if (parsedWeight == null) {
                  setSt(() => err = 'Вес должен быть числом');
                  return;
                }
              }
              setSt(() { submitting = true; err = null; });
              try {
                final initialPoint = parcel['pickup_point_id'] as int?;
                await ApiService.adminUpdateParcel(
                  parcel['id'] as int,
                  trackingCode: code,
                  phone: phoneCtrl.text.trim(),
                  warehouse: warehouseCtrl.text.trim(),
                  note: noteCtrl.text.trim(),
                  weight: parsedWeight,
                  pickupPointId: selectedPoint,
                  clearPickupPoint: selectedPoint == null && initialPoint != null,
                  status: selectedStatus != (parcel['current_status'] as String?) ? selectedStatus : null,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load(q: _searchCtrl.text.isEmpty ? null : _searchCtrl.text);
              } catch (e) {
                setSt(() { submitting = false; err = ApiService.messageFromError(e); });
              }
            },
            child: submitting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Text('Сохранить'),
          ),
        ],
      )),
    );
  }

  Future<void> _showTrackingDialog(Map<String, dynamic> parcel) async {
    final parcelId = parcel['id'] as int;
    await showDialog(
      context: context,
      builder: (ctx) => _TrackingHistoryDialog(parcelId: parcelId, trackingCode: parcel['tracking_code'] as String? ?? ''),
    );
  }

  Future<void> _deleteParcel(Map<String, dynamic> p) async {
    final ok = await _confirmDialog(context, 'Удалить посылку ${p['tracking_code']}?');
    if (!ok) return;
    try {
      await ApiService.adminDeleteParcel(p['id'] as int);
      _load(q: _searchCtrl.text.isEmpty ? null : _searchCtrl.text);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'Поиск по трек-коду или телефону…',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _importCsv,
            icon: const Icon(Icons.upload_file, size: 18),
            label: const Text('CSV'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Создать'),
          ),
        ]),
      ),
      const SizedBox(height: 8),
      if (_loading)
        Expanded(child: _loadingCenter())
      else if (_error != null)
        Expanded(child: _errorWidget(_error!, _load))
      else
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: DataTable(
                headingRowHeight: 40,
                dataRowMinHeight: 42,
                dataRowMaxHeight: 52,
                columns: const [
                  DataColumn(label: Text('Трек-код')),
                  DataColumn(label: Text('Телефон')),
                  DataColumn(label: Text('Статус')),
                  DataColumn(label: Text('Полка')),
                  DataColumn(label: Text('Вес')),
                  DataColumn(label: Text('Создана')),
                  DataColumn(label: Text('')),
                ],
                rows: _parcels.map((p) {
                  final parcel = p as Map<String, dynamic>;
                  final ts = parcel['created_at'] as String? ?? '';
                  final date = ts.length >= 10 ? ts.substring(0, 10) : ts;
                  return DataRow(cells: [
                    DataCell(Text(parcel['tracking_code'] as String? ?? '—',
                        style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600))),
                    DataCell(Text(parcel['phone'] as String? ?? '—')),
                    DataCell(GestureDetector(
                      onTap: () => _showStatusDialog(parcel),
                      child: _StatusChip(parcel['current_status'] as String?),
                    )),
                    DataCell(Text(parcel['shelf_code'] as String? ?? '—', style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                    DataCell(Text(parcel['weight'] != null ? '${parcel['weight']} кг' : '—')),
                    DataCell(Text(date, style: const TextStyle(fontSize: 12, color: Colors.grey))),
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        tooltip: 'Редактировать',
                        onPressed: () => _showEditDialog(parcel),
                      ),
                      IconButton(
                        icon: const Icon(Icons.history, size: 20),
                        tooltip: 'История трекинга',
                        onPressed: () => _showTrackingDialog(parcel),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                        onPressed: () => _deleteParcel(parcel),
                      ),
                    ])),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ),
    ]);
  }

  Future<void> _importCsv() async {
    // Показываем диалог с инструкцией и полем для вставки CSV-текста
    final textCtrl = TextEditingController();
    String? result;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Импорт посылок из CSV'),
        content: SizedBox(
          width: 480,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
              'Формат: tracking_code,phone,weight,pickup_point_id\n'
              'Первая строка — заголовок. Разделитель — запятая.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textCtrl,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'tracking_code,phone,weight,pickup_point_id\n'
                    'CN-001,+77001234567,2.5,1\n'
                    'CN-002,,1.2,',
                border: OutlineInputBorder(),
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text),
            child: const Text('Импортировать'),
          ),
        ],
      ),
    );

    result = textCtrl.text.trim();
    textCtrl.dispose();
    if (result.isEmpty) return;

    try {
      final bytes = result.codeUnits;
      final res = await ApiService.adminImportCsv(bytes, 'import.csv');
      final created = res['created'] ?? 0;
      final skipped = (res['skipped'] as List?)?.length ?? 0;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Создано: $created, пропущено дублей: $skipped'),
        ));
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiService.messageFromError(e))),
        );
      }
    }
  }
}


const _shipmentStatuses = [
  'pending', 'in_transit', 'in_customs', 'arrived_warehouse', 'distributed', 'completed',
];

const _shipmentStatusLabels = {
  'pending': 'Ожидает',
  'in_transit': 'В пути',
  'in_customs': 'Таможня',
  'arrived_warehouse': 'На складе',
  'distributed': 'Распределён по ПВЗ',
  'completed': 'Завершён',
};

class ShipmentsTab extends StatefulWidget {
  const ShipmentsTab({super.key});
  @override
  State<ShipmentsTab> createState() => ShipmentsTabState();
}

class ShipmentsTabState extends State<ShipmentsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<dynamic> _shipments = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.adminGetShipments();
      if (mounted) setState(() { _shipments = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          FilledButton.icon(
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Новый рейс'),
          ),
        ]),
      ),
      if (_loading)
        Expanded(child: _loadingCenter())
      else if (_error != null)
        Expanded(child: _errorWidget(_error!, _load))
      else if (_shipments.isEmpty)
        const Expanded(child: Center(child: Text('Рейсов нет')))
      else
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _shipments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (ctx, i) => _shipmentCard(_shipments[i] as Map<String, dynamic>),
          ),
        ),
    ]);
  }

  Widget _shipmentCard(Map<String, dynamic> s) {
    final status = s['status'] as String? ?? 'pending';
    final label = _shipmentStatusLabels[status] ?? status;
    final color = _shipmentColor(status);
    final count = s['parcel_count'] as int? ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 10, height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s['name'] as String? ?? '—',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
            Chip(
              label: Text(label, style: const TextStyle(fontSize: 12)),
              backgroundColor: color.withValues(alpha: .12),
              side: BorderSide(color: color.withValues(alpha: .3)),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            ),
          ]),
          if ((s['origin'] as String?)?.isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Text('Откуда: ${s['origin']}',
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ],
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.inventory_2_outlined, size: 16, color: Colors.grey.shade600),
            const SizedBox(width: 4),
            Text('$count посылок', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            const Spacer(),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              onPressed: () => _showAddParcelsDialog(s),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Добавить посылки'),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              itemBuilder: (_) => [
                ..._shipmentStatuses.map((st) => PopupMenuItem(
                  value: 'status:$st',
                  child: Row(children: [
                    Container(
                      width: 8, height: 8, margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: _shipmentColor(st), shape: BoxShape.circle,
                      ),
                    ),
                    Text(_shipmentStatusLabels[st] ?? st),
                  ]),
                )),
                const PopupMenuDivider(),
                const PopupMenuItem(value: 'edit', child: Text('Редактировать')),
                const PopupMenuItem(value: 'delete', child: Text('Удалить', style: TextStyle(color: AppColors.danger))),
              ],
              onSelected: (v) async {
                if (v.startsWith('status:')) {
                  final newStatus = v.substring(7);
                  await _changeStatus(s['id'] as int, newStatus, count);
                } else if (v == 'edit') {
                  await _showEditDialog(s);
                } else if (v == 'delete') {
                  await _delete(s['id'] as int, s['name'] as String? ?? '');
                }
              },
            ),
          ]),
        ]),
      ),
    );
  }

  Color _shipmentColor(String status) => switch (status) {
    'pending' => Colors.grey,
    'in_transit' => AppColors.info,
    'in_customs' => AppColors.warning,
    'arrived_warehouse' => AppColors.brand,
    'distributed' => const Color(0xFF8B5CF6),
    'completed' => AppColors.success,
    _ => Colors.grey,
  };

  Future<void> _changeStatus(int id, String status, int parcelCount) async {
    final label = _shipmentStatusLabels[status] ?? status;
    final parcelStatus = const {
      'in_transit': 'В пути',
      'in_customs': 'Таможня',
      'arrived_warehouse': 'На складе',
      'distributed': 'В пункте выдачи',
    }[status];

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Подтвердите смену статуса'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Новый статус рейса: $label'),
          if (parcelStatus != null && parcelCount > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                const Icon(Icons.auto_fix_high, size: 18, color: AppColors.warning),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'Статус "$parcelStatus" будет автоматически применён к $parcelCount посылкам этого рейса.',
                  style: const TextStyle(fontSize: 13),
                )),
              ]),
            ),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Применить')),
        ],
      ),
    );

    if (confirm != true) return;
    try {
      await ApiService.adminUpdateShipmentStatus(id, status);
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiService.messageFromError(e))),
        );
      }
    }
  }

  Future<void> _showAddParcelsDialog(Map<String, dynamic> s) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _AddParcelsDialog(
        shipment: s,
        onSubmitted: () {
          _load();
        },
      ),
    );
  }

  Future<void> _delete(int id, String name) async {
    final ok = await _confirmDialog(context, 'Удалить рейс "$name"? Посылки не удалятся.');
    if (!ok) return;
    try {
      await ApiService.adminDeleteShipment(id);
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiService.messageFromError(e))),
        );
      }
    }
  }

  Future<void> _showEditDialog(Map<String, dynamic> s) async {
    final nameCtrl = TextEditingController(text: s['name'] as String? ?? '');
    final originCtrl = TextEditingController(text: s['origin'] as String? ?? '');
    final noteCtrl = TextEditingController(text: s['note'] as String? ?? '');
    String? err;
    bool submitting = false;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: Text('Редактирование: ${s['name']}'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Название *')),
            const SizedBox(height: 8),
            TextField(controller: originCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Откуда')),
            const SizedBox(height: 8),
            TextField(controller: noteCtrl, enabled: !submitting, maxLines: 2, decoration: const InputDecoration(labelText: 'Примечание')),
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: submitting ? null : () async {
              if (nameCtrl.text.trim().isEmpty) { setSt(() => err = 'Введите название'); return; }
              setSt(() { submitting = true; err = null; });
              try {
                await ApiService.adminUpdateShipment(
                  s['id'] as int,
                  name: nameCtrl.text.trim(),
                  origin: originCtrl.text.trim(),
                  note: noteCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() { submitting = false; err = ApiService.messageFromError(e); });
              }
            },
            child: submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
              : const Text('Сохранить'),
          ),
        ],
      )),
    );
    nameCtrl.dispose(); originCtrl.dispose(); noteCtrl.dispose();
  }

  Future<void> _showCreateDialog() async {
    final nameCtrl = TextEditingController();
    final originCtrl = TextEditingController();
    String? err;
    bool submitting = false;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Новый рейс'),
          content: SizedBox(
            width: 360,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nameCtrl,
                enabled: !submitting,
                decoration: const InputDecoration(labelText: 'Название *', hintText: 'Рейс #48 — май 2026'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: originCtrl,
                enabled: !submitting,
                decoration: const InputDecoration(labelText: 'Откуда', hintText: 'Гуанчжоу'),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
            ]),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: submitting ? null : () async {
                if (nameCtrl.text.trim().isEmpty) {
                  setSt(() => err = 'Введите название');
                  return;
                }
                setSt(() { submitting = true; err = null; });
                try {
                  await ApiService.adminCreateShipment(
                    name: nameCtrl.text.trim(),
                    origin: originCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                } catch (e) {
                  setSt(() {
                    submitting = false;
                    err = ApiService.messageFromError(e);
                  });
                }
              },
              child: submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Создать'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose(); originCtrl.dispose();
  }
}


class UsersTab extends StatefulWidget {
  const UsersTab({super.key});
  @override
  State<UsersTab> createState() => UsersTabState();
}

class UsersTabState extends State<UsersTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<dynamic> _users = [];
  bool _loading = true;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.adminGetUsers();
      if (!mounted) return;
      setState(() { _users = data; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  Future<void> _delete(Map<String, dynamic> u) async {
    final ok = await _confirmDialog(context, 'Удалить пользователя ${u['username']}?');
    if (!ok) return;
    try {
      await ApiService.adminDeleteUser(u['id'] as int);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(e))));
    }
  }

  Future<void> _showEditDialog(Map<String, dynamic> u) async {
    final nameCtrl = TextEditingController(text: u['username'] as String? ?? '');
    final emailCtrl = TextEditingController(text: u['email'] as String? ?? '');
    final phoneCtrl = TextEditingController(text: u['phone'] as String? ?? '');
    final passCtrl = TextEditingController();
    String role = u['role'] as String? ?? 'user';
    bool isVerified = u['is_verified'] == true;
    String? err;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: Text('Редактирование: ${u['username']}'),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nameCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Имя *')),
              const SizedBox(height: 8),
              TextField(controller: emailCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Email *')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Телефон *')),
              const SizedBox(height: 8),
              TextField(controller: passCtrl, enabled: !submitting, obscureText: true, decoration: const InputDecoration(labelText: 'Новый пароль (оставьте пустым)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Роль'),
                items: const [
                  DropdownMenuItem(value: 'user', child: Text('Клиент')),
                  DropdownMenuItem(value: 'worker', child: Text('Сотрудник')),
                  DropdownMenuItem(value: 'admin', child: Text('Админ')),
                ],
                onChanged: submitting ? null : (v) => setSt(() => role = v ?? role),
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Подтверждён'),
                value: isVerified,
                onChanged: submitting ? null : (v) => setSt(() => isVerified = v),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: submitting ? null : () async {
              if (nameCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                setSt(() => err = 'Имя, email и телефон обязательны');
                return;
              }
              setSt(() { submitting = true; err = null; });
              try {
                await ApiService.adminUpdateUser(
                  u['id'] as int,
                  username: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  password: passCtrl.text,
                  role: role,
                  isVerified: isVerified,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() { submitting = false; err = ApiService.messageFromError(e); });
              }
            },
            child: submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
              : const Text('Сохранить'),
          ),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return _loadingCenter();
    if (_error != null) return _errorWidget(_error!, _load);

    final filtered = _users.where((u) {
      final q = _search.toLowerCase();
      if (q.isEmpty) return true;
      return (u['username'] as String? ?? '').toLowerCase().contains(q)
          || (u['email'] as String? ?? '').toLowerCase().contains(q)
          || (u['phone'] as String? ?? '').toLowerCase().contains(q);
    }).toList();

    const roleLabel = {'user': 'Клиент', 'worker': 'Сотрудник', 'admin': 'Админ'};

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: TextField(
          decoration: const InputDecoration(
            hintText: 'Поиск по имени, email, телефону…',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _search = v),
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DataTable(
              headingRowHeight: 40,
              columns: const [
                DataColumn(label: Text('Имя')),
                DataColumn(label: Text('Email')),
                DataColumn(label: Text('Телефон')),
                DataColumn(label: Text('Роль')),
                DataColumn(label: Text('Подтверждён')),
                DataColumn(label: Text('')),
              ],
              rows: filtered.map((u) {
                final user = u as Map<String, dynamic>;
                final role = user['role'] as String? ?? 'user';
                return DataRow(cells: [
                  DataCell(Text(user['username'] as String? ?? '—', style: const TextStyle(fontWeight: FontWeight.w600))),
                  DataCell(Text(user['email'] as String? ?? '—')),
                  DataCell(Text(user['phone'] as String? ?? '—')),
                  DataCell(Chip(
                    label: Text(roleLabel[role] ?? role, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    backgroundColor: role == 'admin'
                        ? AppColors.brand.withValues(alpha: .12)
                        : Colors.grey.withValues(alpha: .12),
                  )),
                  DataCell(Icon(
                    user['is_verified'] == true ? Icons.check_circle : Icons.cancel_outlined,
                    color: user['is_verified'] == true ? const Color(0xFF22C55E) : Colors.grey,
                    size: 20,
                  )),
                  DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      tooltip: 'Редактировать',
                      onPressed: () => _showEditDialog(user),
                    ),
                    if (role != 'admin')
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                        onPressed: () => _delete(user),
                      ),
                  ])),
                ]);
              }).toList(),
            ),
          ),
        ),
      ),
    ]);
  }
}


class WorkersTab extends StatefulWidget {
  const WorkersTab({super.key});
  @override
  State<WorkersTab> createState() => WorkersTabState();
}

class WorkersTabState extends State<WorkersTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<dynamic> _workers = [];
  List<dynamic> _points = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.adminGetWorkers(),
        ApiService().listPickupPoints(),
      ]);
      if (!mounted) return;
      setState(() {
        _workers = results[0];
        _points = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  Future<void> _showCreateDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    int? selectedPoint;
    String? err;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Новый сотрудник'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Имя *')),
            const SizedBox(height: 8),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email *')),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Телефон * (+77...)')),
            const SizedBox(height: 8),
            TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Пароль *')),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: selectedPoint,
              decoration: const InputDecoration(labelText: 'Пункт выдачи *'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Выберите пункт…')),
                ..._points.map((p) => DropdownMenuItem<int>(
                  value: p['id'] as int,
                  child: Text(p['name'] as String? ?? ''),
                )),
              ],
              onChanged: (v) => setSt(() => selectedPoint = v),
            ),
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty ||
                  phoneCtrl.text.trim().isEmpty || passCtrl.text.isEmpty || selectedPoint == null) {
                setSt(() => err = 'Заполните все поля');
                return;
              }
              try {
                await ApiService().createWorker(
                  name: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  password: passCtrl.text,
                  pickupPointId: selectedPoint,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() => err = ApiService.messageFromError(e));
              }
            },
            child: const Text('Создать'),
          ),
        ],
      )),
    );
  }

  Future<void> _delete(Map<String, dynamic> w) async {
    final ok = await _confirmDialog(context, 'Удалить сотрудника ${w['username']}?');
    if (!ok) return;
    try {
      await ApiService.adminDeleteWorker(w['id'] as int);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(e))));
    }
  }

  Future<void> _showEditDialog(Map<String, dynamic> w) async {
    final nameCtrl = TextEditingController(text: w['username'] as String? ?? '');
    final emailCtrl = TextEditingController(text: w['email'] as String? ?? '');
    final phoneCtrl = TextEditingController(text: w['phone'] as String? ?? '');
    final passCtrl = TextEditingController();
    int? selectedPoint = w['pickup_point_id'] as int?;
    String? err;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: Text('Редактирование: ${w['username']}'),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nameCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Имя *')),
              const SizedBox(height: 8),
              TextField(controller: emailCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Email *')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Телефон *')),
              const SizedBox(height: 8),
              TextField(controller: passCtrl, enabled: !submitting, obscureText: true, decoration: const InputDecoration(labelText: 'Новый пароль (оставьте пустым)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: selectedPoint,
                decoration: const InputDecoration(labelText: 'Пункт выдачи'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Не выбран')),
                  ..._points.map((p) => DropdownMenuItem<int?>(
                    value: p['id'] as int,
                    child: Text(p['name'] as String? ?? ''),
                  )),
                ],
                onChanged: submitting ? null : (v) => setSt(() => selectedPoint = v),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: submitting ? null : () async {
              if (nameCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                setSt(() => err = 'Имя, email и телефон обязательны');
                return;
              }
              setSt(() { submitting = true; err = null; });
              try {
                await ApiService.adminUpdateWorker(
                  w['id'] as int,
                  username: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  password: passCtrl.text,
                  pickupPointId: selectedPoint,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() { submitting = false; err = ApiService.messageFromError(e); });
              }
            },
            child: submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
              : const Text('Сохранить'),
          ),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return _loadingCenter();
    if (_error != null) return _errorWidget(_error!, _load);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Добавить сотрудника'),
          ),
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DataTable(
              headingRowHeight: 40,
              columns: const [
                DataColumn(label: Text('Имя')),
                DataColumn(label: Text('Email')),
                DataColumn(label: Text('Телефон')),
                DataColumn(label: Text('Пункт выдачи')),
                DataColumn(label: Text('')),
              ],
              rows: _workers.map((w) {
                final worker = w as Map<String, dynamic>;
                return DataRow(cells: [
                  DataCell(Text(worker['username'] as String? ?? '—', style: const TextStyle(fontWeight: FontWeight.w600))),
                  DataCell(Text(worker['email'] as String? ?? '—')),
                  DataCell(Text(worker['phone'] as String? ?? '—')),
                  DataCell(Text(worker['pickup_point_name'] as String? ?? '—')),
                  DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      tooltip: 'Редактировать',
                      onPressed: () => _showEditDialog(worker),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                      onPressed: () => _delete(worker),
                    ),
                  ])),
                ]);
              }).toList(),
            ),
          ),
        ),
      ),
    ]);
  }
}


class PickupPointsTab extends StatefulWidget {
  const PickupPointsTab({super.key});
  @override
  State<PickupPointsTab> createState() => PickupPointsTabState();
}

class PickupPointsTabState extends State<PickupPointsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<dynamic> _points = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService().listPickupPoints();
      if (!mounted) return;
      setState(() { _points = data; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  Future<void> _showCreateDialog() async {
    final nameCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String? err;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Новый пункт выдачи'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Название *')),
            const SizedBox(height: 8),
            TextField(controller: cityCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Город')),
            const SizedBox(height: 8),
            TextField(controller: addrCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Адрес')),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Телефон')),
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ],
          ]),
        ),
        actions: [
          TextButton(
            onPressed: submitting ? null : () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: submitting ? null : () async {
              if (nameCtrl.text.trim().isEmpty) {
                setSt(() => err = 'Укажите название');
                return;
              }
              setSt(() { submitting = true; err = null; });
              try {
                await ApiService().createPickupPoint(
                  name: nameCtrl.text.trim(),
                  city: cityCtrl.text.trim().isEmpty ? null : cityCtrl.text.trim(),
                  address: addrCtrl.text.trim().isEmpty ? null : addrCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() {
                  submitting = false;
                  err = ApiService.messageFromError(e);
                });
              }
            },
            child: submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Создать'),
          ),
        ],
      )),
    );
  }

  Future<void> _showEditDialog(Map<String, dynamic> p) async {
    final nameCtrl = TextEditingController(text: p['name'] as String? ?? '');
    final cityCtrl = TextEditingController(text: p['city'] as String? ?? '');
    final addrCtrl = TextEditingController(text: p['address'] as String? ?? '');
    final phoneCtrl = TextEditingController(text: p['phone'] as String? ?? '');
    String? err;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: Text('Редактирование: ${p['name']}'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Название *')),
            const SizedBox(height: 8),
            TextField(controller: cityCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Город')),
            const SizedBox(height: 8),
            TextField(controller: addrCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Адрес')),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Телефон')),
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: submitting ? null : () async {
              if (nameCtrl.text.trim().isEmpty) { setSt(() => err = 'Укажите название'); return; }
              setSt(() { submitting = true; err = null; });
              try {
                await ApiService.adminUpdatePickupPoint(
                  p['id'] as int,
                  name: nameCtrl.text.trim(),
                  city: cityCtrl.text.trim().isEmpty ? null : cityCtrl.text.trim(),
                  address: addrCtrl.text.trim().isEmpty ? null : addrCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() { submitting = false; err = ApiService.messageFromError(e); });
              }
            },
            child: submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
              : const Text('Сохранить'),
          ),
        ],
      )),
    );
  }

  Future<void> _delete(Map<String, dynamic> p) async {
    final ok = await _confirmDialog(context, 'Удалить пункт «${p['name']}»?');
    if (!ok) return;
    try {
      await ApiService.adminDeletePickupPoint(p['id'] as int);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return _loadingCenter();
    if (_error != null) return _errorWidget(_error!, _load);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Добавить пункт'),
          ),
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DataTable(
              headingRowHeight: 40,
              columns: const [
                DataColumn(label: Text('Название')),
                DataColumn(label: Text('Город')),
                DataColumn(label: Text('Адрес')),
                DataColumn(label: Text('Телефон')),
                DataColumn(label: Text('')),
              ],
              rows: _points.map((p) {
                final point = p as Map<String, dynamic>;
                return DataRow(cells: [
                  DataCell(Text(point['name'] as String? ?? '—', style: const TextStyle(fontWeight: FontWeight.w600))),
                  DataCell(Text(point['city'] as String? ?? '—')),
                  DataCell(Text(point['address'] as String? ?? '—')),
                  DataCell(Text(point['phone'] as String? ?? '—')),
                  DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      tooltip: 'Редактировать',
                      onPressed: () => _showEditDialog(point),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                      onPressed: () => _delete(point),
                    ),
                  ])),
                ]);
              }).toList(),
            ),
          ),
        ),
      ),
    ]);
  }
}


class NewsTab extends StatefulWidget {
  const NewsTab({super.key});
  @override
  State<NewsTab> createState() => NewsTabState();
}

class NewsTabState extends State<NewsTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<NewsItem> _news = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.fetchNews();
      if (!mounted) return;
      setState(() { _news = data; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  Future<void> _showCreateDialog() async {
    final titleRu = TextEditingController();
    final titleKk = TextEditingController();
    final titleEn = TextEditingController();
    final contentRu = TextEditingController();
    final contentKk = TextEditingController();
    final contentEn = TextEditingController();
    final imageCtrl = TextEditingController();
    String? err;
    bool submitting = false;

    InputDecoration deco(String label, {bool required = false}) =>
        InputDecoration(
          labelText: required ? '$label *' : label,
          alignLabelWithHint: true,
        );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Новая новость'),
          content: SizedBox(
            width: 560,
            height: 520,
            child: DefaultTabController(
              length: 3,
              child: Column(children: [
                const TabBar(
                  isScrollable: false,
                  tabs: [
                    Tab(text: 'RU'),
                    Tab(text: 'KK'),
                    Tab(text: 'EN'),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(children: [
                    Column(children: [
                      TextField(controller: titleRu, enabled: !submitting,
                          decoration: deco('Заголовок', required: true)),
                      const SizedBox(height: 8),
                      Expanded(
                        child: TextField(
                          controller: contentRu,
                          enabled: !submitting,
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                          decoration: deco('Текст', required: true),
                        ),
                      ),
                    ]),
                    Column(children: [
                      TextField(controller: titleKk, enabled: !submitting,
                          decoration: deco('Заголовок (қазақша)')),
                      const SizedBox(height: 8),
                      Expanded(
                        child: TextField(
                          controller: contentKk,
                          enabled: !submitting,
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                          decoration: deco('Мәтін (қазақша)'),
                        ),
                      ),
                    ]),
                    Column(children: [
                      TextField(controller: titleEn, enabled: !submitting,
                          decoration: deco('Title (English)')),
                      const SizedBox(height: 8),
                      Expanded(
                        child: TextField(
                          controller: contentEn,
                          enabled: !submitting,
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                          decoration: deco('Body (English)'),
                        ),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 8),
                TextField(controller: imageCtrl, enabled: !submitting,
                    decoration: const InputDecoration(
                      labelText: 'Ссылка на изображение (необязательно)',
                    )),
                if (err != null) ...[
                  const SizedBox(height: 8),
                  Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                ],
              ]),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: submitting ? null : () async {
                final t = titleRu.text.trim();
                final c = contentRu.text.trim();
                if (t.isEmpty || c.isEmpty) {
                  setSt(() => err = 'Заполните заголовок и текст на русском');
                  return;
                }
                setSt(() { submitting = true; err = null; });
                try {
                  await ApiService.adminCreateNews(
                    title: t,
                    content: c,
                    titleKk: titleKk.text.trim().isEmpty ? null : titleKk.text.trim(),
                    titleEn: titleEn.text.trim().isEmpty ? null : titleEn.text.trim(),
                    contentKk: contentKk.text.trim().isEmpty ? null : contentKk.text.trim(),
                    contentEn: contentEn.text.trim().isEmpty ? null : contentEn.text.trim(),
                    image: imageCtrl.text.trim().isEmpty ? null : imageCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                } catch (e) {
                  setSt(() {
                    submitting = false;
                    err = ApiService.messageFromError(e);
                  });
                }
              },
              child: submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Создать'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(NewsItem n) async {
    final titleRu = TextEditingController(text: n.title);
    final titleKk = TextEditingController(text: n.titleKk);
    final titleEn = TextEditingController(text: n.titleEn);
    final contentRu = TextEditingController(text: n.content);
    final contentKk = TextEditingController(text: n.contentKk);
    final contentEn = TextEditingController(text: n.contentEn);
    final imageCtrl = TextEditingController(text: n.image);
    String? err;
    bool submitting = false;

    InputDecoration deco(String label, {bool required = false}) =>
        InputDecoration(labelText: required ? '$label *' : label, alignLabelWithHint: true);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: Text('Редактирование: ${n.title}'),
        content: SizedBox(
          width: 560,
          height: 520,
          child: DefaultTabController(
            length: 3,
            child: Column(children: [
              const TabBar(tabs: [Tab(text: 'RU'), Tab(text: 'KK'), Tab(text: 'EN')]),
              const SizedBox(height: 8),
              Expanded(
                child: TabBarView(children: [
                  Column(children: [
                    TextField(controller: titleRu, enabled: !submitting, decoration: deco('Заголовок', required: true)),
                    const SizedBox(height: 8),
                    Expanded(child: TextField(controller: contentRu, enabled: !submitting, maxLines: null, expands: true, textAlignVertical: TextAlignVertical.top, decoration: deco('Текст', required: true))),
                  ]),
                  Column(children: [
                    TextField(controller: titleKk, enabled: !submitting, decoration: deco('Заголовок (қазақша)')),
                    const SizedBox(height: 8),
                    Expanded(child: TextField(controller: contentKk, enabled: !submitting, maxLines: null, expands: true, textAlignVertical: TextAlignVertical.top, decoration: deco('Мәтін (қазақша)'))),
                  ]),
                  Column(children: [
                    TextField(controller: titleEn, enabled: !submitting, decoration: deco('Title (English)')),
                    const SizedBox(height: 8),
                    Expanded(child: TextField(controller: contentEn, enabled: !submitting, maxLines: null, expands: true, textAlignVertical: TextAlignVertical.top, decoration: deco('Body (English)'))),
                  ]),
                ]),
              ),
              const SizedBox(height: 8),
              TextField(controller: imageCtrl, enabled: !submitting, decoration: const InputDecoration(labelText: 'Ссылка на изображение (необязательно)')),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ],
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: submitting ? null : () async {
              final t = titleRu.text.trim();
              final c = contentRu.text.trim();
              if (t.isEmpty || c.isEmpty) { setSt(() => err = 'Заполните заголовок и текст на русском'); return; }
              setSt(() { submitting = true; err = null; });
              try {
                await ApiService.adminUpdateNews(
                  n.id,
                  title: t,
                  content: c,
                  titleKk: titleKk.text.trim(),
                  titleEn: titleEn.text.trim(),
                  contentKk: contentKk.text.trim(),
                  contentEn: contentEn.text.trim(),
                  image: imageCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              } catch (e) {
                setSt(() { submitting = false; err = ApiService.messageFromError(e); });
              }
            },
            child: submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
              : const Text('Сохранить'),
          ),
        ],
      )),
    );
  }

  Future<void> _delete(NewsItem n) async {
    final ok = await _confirmDialog(context, 'Удалить новость «${n.title}»?');
    if (!ok) return;
    try {
      await ApiService.adminDeleteNews(n.id);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return _loadingCenter();
    if (_error != null) return _errorWidget(_error!, _load);

    return _TabShell(
      onRefresh: _load,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Добавить новость'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_news.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Новостей нет', style: TextStyle(color: Colors.grey))))
        else
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: _news.map((item) {
              return SizedBox(
                width: 300,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    item.image.isNotEmpty
                      ? Image.network(
                          item.image,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(height: 0),
                        )
                      : Container(
                          height: 80,
                          color: AppColors.brand.withValues(alpha: .08),
                          child: const Center(child: Icon(Icons.newspaper_outlined, size: 36, color: AppColors.brand)),
                        ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.date, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Text(item.content, style: const TextStyle(fontSize: 13, color: Colors.grey), maxLines: 3, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            TextButton.icon(
                              onPressed: () => _showEditDialog(item),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Изменить', style: TextStyle(fontSize: 13)),
                            ),
                            TextButton.icon(
                              onPressed: () => _delete(item),
                              icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                              label: const Text('Удалить', style: TextStyle(color: AppColors.danger, fontSize: 13)),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ]),
                ),
              );
            }).toList(),
          ),
      ]),
    );
  }
}


class _AddParcelsDialog extends StatefulWidget {
  const _AddParcelsDialog({required this.shipment, required this.onSubmitted});

  final Map<String, dynamic> shipment;
  final VoidCallback onSubmitted;

  @override
  State<_AddParcelsDialog> createState() => _AddParcelsDialogState();
}

class _AddParcelsDialogState extends State<_AddParcelsDialog> {
  List<Map<String, dynamic>> _all = [];
  final Set<int> _selected = {};
  String _query = '';
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.adminGetUnassignedParcels();
      if (!mounted) return;
      setState(() {
        _all = data.cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.messageFromError(e);
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_query.isEmpty) return _all;
    final q = _query.toLowerCase();
    return _all.where((p) {
      final code = (p['tracking_code'] as String? ?? '').toLowerCase();
      final phone = (p['phone'] as String? ?? '').toLowerCase();
      return code.contains(q) || phone.contains(q);
    }).toList();
  }

  Future<void> _submit() async {
    if (_selected.isEmpty) return;
    final codes = _all
        .where((p) => _selected.contains(p['id'] as int))
        .map((p) => p['tracking_code'] as String)
        .toList();
    setState(() => _submitting = true);
    try {
      final res = await ApiService.adminAddParcelsToShipment(
        widget.shipment['id'] as int,
        codes,
      );
      if (!mounted) return;
      final added = (res['added'] as List?)?.length ?? 0;
      final alreadyAssigned = res['already_assigned'] as List? ?? [];
      final notFound = res['not_found'] as List? ?? [];
      Navigator.of(context).pop();
      final messenger = ScaffoldMessenger.maybeOf(context);
      final parts = <String>['Добавлено: $added'];
      if (alreadyAssigned.isNotEmpty) {
        parts.add('уже в другом рейсе: ${alreadyAssigned.join(', ')}');
      }
      if (notFound.isNotEmpty) {
        parts.add('не найдено: ${notFound.join(', ')}');
      }
      messenger?.showSnackBar(SnackBar(content: Text(parts.join(' · '))));
      widget.onSubmitted();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = ApiService.messageFromError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final allFilteredSelected = filtered.isNotEmpty &&
        filtered.every((p) => _selected.contains(p['id'] as int));

    return AlertDialog(
      title: Text('Добавить посылки → ${widget.shipment['name']}'),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      content: SizedBox(
        width: 520,
        height: 480,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              enabled: !_submitting,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 18),
                hintText: 'Поиск по трек-коду или телефону',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Свободных посылок: ${_all.length}'
                  '${_query.isNotEmpty ? " · показано: ${filtered.length}" : ""}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const Spacer(),
                if (_selected.isNotEmpty)
                  TextButton.icon(
                    onPressed: _submitting ? null : () => setState(_selected.clear),
                    icon: const Icon(Icons.clear, size: 16),
                    label: Text('Снять (${_selected.length})'),
                  ),
                if (filtered.isNotEmpty)
                  TextButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => setState(() {
                              if (allFilteredSelected) {
                                for (final p in filtered) {
                                  _selected.remove(p['id'] as int);
                                }
                              } else {
                                for (final p in filtered) {
                                  _selected.add(p['id'] as int);
                                }
                              }
                            }),
                    icon: Icon(
                      allFilteredSelected
                          ? Icons.indeterminate_check_box_outlined
                          : Icons.select_all,
                      size: 16,
                    ),
                    label: Text(allFilteredSelected ? 'Снять все' : 'Выбрать все'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!,
                                  style: const TextStyle(
                                      color: AppColors.danger, fontSize: 13),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _load,
                                child: const Text('Повторить'),
                              ),
                            ],
                          ),
                        )
                      : filtered.isEmpty
                          ? const Center(
                              child: Text(
                                'Нет свободных посылок',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final p = filtered[i];
                                final id = p['id'] as int;
                                final selected = _selected.contains(id);
                                return CheckboxListTile(
                                  value: selected,
                                  onChanged: _submitting
                                      ? null
                                      : (v) => setState(() {
                                            if (v == true) {
                                              _selected.add(id);
                                            } else {
                                              _selected.remove(id);
                                            }
                                          }),
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  dense: true,
                                  title: Text(
                                    p['tracking_code'] as String? ?? '—',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14),
                                  ),
                                  subtitle: Text(
                                    [
                                      if ((p['phone'] as String?)
                                              ?.isNotEmpty ==
                                          true)
                                        p['phone'],
                                      if (p['weight'] != null)
                                        '${p['weight']} кг',
                                    ].whereType<String>().join(' · '),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: (_submitting || _selected.isEmpty) ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : Text(_selected.isEmpty
                  ? 'Добавить'
                  : 'Добавить (${_selected.length})'),
        ),
      ],
    );
  }
}


class _TrackingHistoryDialog extends StatefulWidget {
  const _TrackingHistoryDialog({required this.parcelId, required this.trackingCode});
  final int parcelId;
  final String trackingCode;
  @override
  State<_TrackingHistoryDialog> createState() => _TrackingHistoryDialogState();
}

class _TrackingHistoryDialogState extends State<_TrackingHistoryDialog> {
  List<dynamic> _events = [];
  bool _loading = true;
  String? _error;
  String _newStatus = 'created';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getTrackingByParcel(widget.parcelId);
      if (mounted) setState(() { _events = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = ApiService.messageFromError(e); _loading = false; });
    }
  }

  Future<void> _add() async {
    try {
      await ApiService.adminAddTrackingEvent(widget.parcelId, _newStatus);
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(e))));
      }
    }
  }

  Future<void> _editEvent(Map<String, dynamic> e) async {
    String selected = e['status'] as String? ?? 'created';
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) => AlertDialog(
        title: const Text('Изменить статус события'),
        content: DropdownButtonFormField<String>(
          initialValue: selected,
          items: _parcelStatuses.map((s) => DropdownMenuItem(value: s, child: Text(_statusLabels[s] ?? s))).toList(),
          onChanged: (v) => setSt(() => selected = v ?? selected),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, selected), child: const Text('Сохранить')),
        ],
      )),
    );
    if (res == null) return;
    try {
      await ApiService.adminUpdateTrackingEvent(e['id'] as int, res);
      _load();
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(err))));
    }
  }

  Future<void> _deleteEvent(Map<String, dynamic> e) async {
    final ok = await _confirmDialog(context, 'Удалить событие "${_statusLabels[e['status']] ?? e['status']}"?');
    if (!ok) return;
    try {
      await ApiService.adminDeleteTrackingEvent(e['id'] as int);
      _load();
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiService.messageFromError(err))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('История: ${widget.trackingCode}'),
      content: SizedBox(
        width: 480,
        height: 460,
        child: Column(children: [
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _newStatus,
                decoration: const InputDecoration(labelText: 'Новый статус', isDense: true),
                items: _parcelStatuses.map((s) => DropdownMenuItem(value: s, child: Text(_statusLabels[s] ?? s))).toList(),
                onChanged: (v) => setState(() => _newStatus = v ?? _newStatus),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add, size: 18), label: const Text('Добавить')),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.danger)))
                : _events.isEmpty
                  ? const Center(child: Text('Событий нет'))
                  : ListView.separated(
                      itemCount: _events.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final e = _events[i] as Map<String, dynamic>;
                        final ts = e['timestamp'] as String? ?? '';
                        return ListTile(
                          dense: true,
                          title: Text(_statusLabels[e['status']] ?? e['status'] as String? ?? '—'),
                          subtitle: Text(ts.length >= 16 ? ts.substring(0, 16).replaceAll('T', ' ') : ts,
                              style: const TextStyle(fontSize: 12)),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _editEvent(e)),
                            IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger), onPressed: () => _deleteEvent(e)),
                          ]),
                        );
                      },
                    ),
          ),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть'))],
    );
  }
}


Future<bool> _confirmDialog(BuildContext context, String message) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Подтверждение'),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Удалить'),
        ),
      ],
    ),
  );
  return result == true;
}
