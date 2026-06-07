import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/api_service.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/auth_scaffold.dart';
import 'scan_place_screen.dart' show WorkerAppBar;

enum _IssueState { scan, showInfo, done }

class ScanIssueScreen extends StatefulWidget {
  const ScanIssueScreen({super.key});

  @override
  State<ScanIssueScreen> createState() => _ScanIssueScreenState();
}

class _ScanIssueScreenState extends State<ScanIssueScreen> {
  _IssueState _state = _IssueState.scan;
  String? _trackingCode;
  Map<String, dynamic>? _parcel;
  bool _loading = false;
  String? _error;
  bool _scanned = false;

  final MobileScannerController _ctrl = MobileScannerController();

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value == null) return;
    _scanned = true;
    _ctrl.stop();
    setState(() {
      _trackingCode = value;
      _state = _IssueState.showInfo;
    });
    _loadParcel(value);
  }

  Future<void> _loadParcel(String code) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ApiService().workerListParcels();
      final found = list
          .cast<Map<String, dynamic>>()
          .where((p) => p['tracking_code'] == code)
          .firstOrNull;
      if (found == null) {
        setState(() => _error = 'Посылка "$code" не найдена в пункте');
      } else {
        setState(() => _parcel = found);
      }
    } catch (e) {
      setState(() => _error = ApiService.messageFromError(e));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _issue() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ApiService().workerIssueParcel(_trackingCode!);
      setState(() => _state = _IssueState.done);
    } catch (e) {
      setState(() => _error = ApiService.messageFromError(e));
    } finally {
      setState(() => _loading = false);
    }
  }

  void _reset() {
    setState(() {
      _state = _IssueState.scan;
      _trackingCode = null;
      _parcel = null;
      _error = null;
      _scanned = false;
    });
    _ctrl.start();
  }

  @override
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: WorkerAppBar(title: 'Выдача'),
      body: switch (_state) {
        _IssueState.scan => _scannerView(),
        _IssueState.showInfo => _infoView(),
        _IssueState.done => _doneView(),
      },
    );
  }

  Widget _scannerView() {
    return Column(
      children: [
        SizedBox(
          height: 72,
          child: Container(
            margin: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppColors.success,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: Text(
                    'Сканируйте QR-код посылки клиента',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFF0F8043),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Stack(
                children: [
                  MobileScanner(controller: _ctrl, onDetect: _onDetect),
                  Center(
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 88),
      ],
    );
  }

  Widget _infoView() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 56, color: AppColors.danger),
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.danger),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Назад',
                icon: Icons.arrow_back_rounded,
                onPressed: _reset,
                variant: AppButtonVariant.secondary,
                fullWidth: false,
              ),
            ],
          ),
        ),
      );
    }

    final p = _parcel!;
    final shelf = p['shelf_code'] as String?;
    final hasShelf = shelf != null && shelf.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            color: hasShelf ? AppColors.warningSoft : AppColors.dangerSoft,
            shadows: const [],
            child: Row(
              children: [
                Icon(
                  Icons.shelves,
                  size: 40,
                  color: hasShelf
                      ? const Color(0xFFB45309)
                      : AppColors.danger,
                ),
                const SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Место хранения',
                      style: TextStyle(
                        fontSize: 12,
                        color: hasShelf
                            ? const Color(0xFFB45309)
                            : AppColors.danger,
                      ),
                    ),
                    Text(
                      hasShelf ? shelf : 'Не размещена',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: hasShelf
                            ? const Color(0xFFB45309)
                            : AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _row('Трек-код', p['tracking_code'] ?? '—',
              Icons.inventory_2_rounded),
          _row('Телефон', p['phone'] ?? '—', Icons.phone_outlined),
          _row(
            'Вес',
            p['weight'] != null ? '${p['weight']} кг' : '—',
            Icons.scale_rounded,
          ),
          _row('Статус', _statusRu(p['current_status']),
              Icons.info_outline_rounded),
          const SizedBox(height: AppSpacing.lg),
          if (_error != null) ...[
            InlineError(message: _error!),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: _loading ? 'Выдача…' : 'Выдать клиенту',
            icon: Icons.handshake_rounded,
            onPressed: _loading ? null : _issue,
            isLoading: _loading,
            size: AppButtonSize.lg,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(onPressed: _reset, child: const Text('Отмена')),
        ],
      ),
    );
  }

  Widget _doneView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.check_rounded,
                size: 44,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Посылка выдана',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _trackingCode ?? '',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.inkMuted,
                  ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'Выдать следующую',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: _reset,
              size: AppButtonSize.lg,
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.brand, size: 20),
            const SizedBox(width: AppSpacing.md),
            Text(
              label,
              style: const TextStyle(color: AppColors.inkMuted, fontSize: 13),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusRu(String? s) {
    const map = {
      'created': 'Создана',
      'in_transit': 'В пути',
      'in_customs': 'Таможня',
      'arrived_warehouse': 'На складе',
      'arrived_at_pickup': 'В пункте',
      'ready_for_pickup': 'Готова к выдаче',
      'out_for_delivery': 'Доставляется',
      'delivered': 'Выдана',
      'canceled': 'Отменена',
    };
    return map[s] ?? s ?? '—';
  }
}
