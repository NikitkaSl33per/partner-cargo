import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/api_service.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/auth_scaffold.dart';

enum _PlaceState { scanParcel, scanShelf, confirm, done }

class ScanPlaceScreen extends StatefulWidget {
  const ScanPlaceScreen({super.key});

  @override
  State<ScanPlaceScreen> createState() => _ScanPlaceScreenState();
}

class _ScanPlaceScreenState extends State<ScanPlaceScreen> {
  _PlaceState _state = _PlaceState.scanParcel;
  String? _trackingCode;
  String? _shelfCode;
  bool _loading = false;
  String? _error;
  bool _scanned = false;

  final MobileScannerController _ctrl = MobileScannerController();

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value == null) return;
    _scanned = true;

    if (_state == _PlaceState.scanParcel) {
      if (value.startsWith('SHELF:')) {
        _scanned = false;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Это QR-код полки. Сначала отсканируйте посылку.'),
            backgroundColor: AppColors.warning,
          ));
        }
        return;
      }
      HapticFeedback.mediumImpact();
      setState(() {
        _trackingCode = value;
        _state = _PlaceState.scanShelf;
        _scanned = false;
      });
    } else if (_state == _PlaceState.scanShelf) {
      if (!value.startsWith('SHELF:')) {
        _scanned = false;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Это не QR-код полки. Отсканируйте метку с полки (SHELF:…).'),
            backgroundColor: AppColors.danger,
          ));
        }
        return;
      }
      HapticFeedback.mediumImpact();
      setState(() {
        _shelfCode = value.substring('SHELF:'.length);
        _state = _PlaceState.confirm;
      });
    }
  }

  Future<void> _confirm() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ApiService().workerPlaceParcel(_trackingCode!, _shelfCode!);
      setState(() => _state = _PlaceState.done);
    } catch (e) {
      setState(() => _error = ApiService.messageFromError(e));
    } finally {
      setState(() => _loading = false);
    }
  }

  void _reset() {
    setState(() {
      _state = _PlaceState.scanParcel;
      _trackingCode = null;
      _shelfCode = null;
      _error = null;
      _scanned = false;
    });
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
      appBar: WorkerAppBar(title: 'Размещение'),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_state) {
      case _PlaceState.scanParcel:
        return _scanner(
          hint: 'Сканируйте QR-код посылки',
          icon: Icons.inventory_2_rounded,
          color: AppColors.brand,
        );
      case _PlaceState.scanShelf:
        return _scanner(
          hint: 'Посылка $_trackingCode\nТеперь сканируйте полку',
          icon: Icons.shelves,
          color: AppColors.info,
        );
      case _PlaceState.confirm:
        return _confirmView();
      case _PlaceState.done:
        return _doneView();
    }
  }

  Widget _scanner({
    required String hint,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        SizedBox(
          height: 72,
          child: Container(
            margin: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    hint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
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
                  MobileScanner(key: ValueKey(_state), controller: _ctrl, onDetect: _onDetect),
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
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: _ScaleButton(
              label: 'Начать заново',
              icon: Icons.refresh_rounded,
              onPressed: _reset,
            ),
          ),
        ),
      ],
    );
  }

  Widget _confirmView() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.xl),
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 36,
              color: AppColors.brand,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Подтвердите размещение',
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          _infoCard('Трек-код', _trackingCode ?? '—',
              Icons.inventory_2_rounded),
          const SizedBox(height: AppSpacing.sm),
          _infoCard('Полка', _shelfCode ?? '—', Icons.shelves),
          const SizedBox(height: AppSpacing.lg),
          if (_error != null) ...[
            InlineError(message: _error!),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: _loading ? 'Сохранение…' : 'Подтвердить',
            icon: Icons.check_rounded,
            onPressed: _loading ? null : _confirm,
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
                Icons.inventory_2_rounded,
                size: 44,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Посылка размещена',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Полка $_shelfCode',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.inkMuted,
                  ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'Разместить следующую',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: _reset,
              size: AppButtonSize.lg,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(String label, String value, IconData icon) {

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: AppColors.brandDark),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: Theme.of(context).textTheme.bodySmall),
                Text(value,
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScaleButton extends StatefulWidget {
  const _ScaleButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  State<_ScaleButton> createState() => _ScaleButtonState();
}

class _ScaleButtonState extends State<_ScaleButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 100),
    reverseDuration: const Duration(milliseconds: 180),
    lowerBound: 0.93,
    upperBound: 1.0,
    value: 1.0,
  );

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    HapticFeedback.lightImpact();
    await _ac.reverse();
    await _ac.forward();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: _tap,
      child: AnimatedBuilder(
        animation: _ac,
        builder: (_, child) => Transform.scale(scale: _ac.value, child: child),
        child: Container(
          height: 48,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, size: 18, color: isDark ? AppColors.inkOnDark : AppColors.ink),
              const SizedBox(width: AppSpacing.sm),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.inkOnDark : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkerAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WorkerAppBar({required this.title});
  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      title: Text(
        title,
        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.logout_rounded, color: isDark ? AppColors.inkOnDark : AppColors.ink),
          tooltip: 'Выйти',
          onPressed: () => ApiService.logout(context),
        ),
      ],
    );
  }
}
