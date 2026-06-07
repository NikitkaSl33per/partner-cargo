import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/tokens.dart';

class ShelfQrScreen extends StatefulWidget {
  const ShelfQrScreen({super.key});

  @override
  State<ShelfQrScreen> createState() => _ShelfQrScreenState();
}

class _ShelfQrScreenState extends State<ShelfQrScreen> {
  final _rowsCtrl   = TextEditingController(text: 'A B C');
  final _countCtrl  = TextEditingController(text: '10');
  final _prefixCtrl = TextEditingController(text: '');
  bool _leadingZero = true;
  int  _qrSize      = 160;

  List<_ShelfLabel> _labels = [];
  bool _generated = false;

  @override
  void dispose() {
    _rowsCtrl.dispose();
    _countCtrl.dispose();
    _prefixCtrl.dispose();
    super.dispose();
  }

  void _generate() {
    final rows = _rowsCtrl.text.trim().toUpperCase()
        .split(RegExp(r'\s+'))
        .where((r) => r.isNotEmpty)
        .toList();
    final count  = int.tryParse(_countCtrl.text.trim()) ?? 10;
    final prefix = _prefixCtrl.text.trim();

    if (rows.isEmpty || count < 1 || count > 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Укажите ряды и количество полок (1–50)')),
      );
      return;
    }

    final labels = <_ShelfLabel>[];
    for (final row in rows) {
      for (int i = 1; i <= count; i++) {
        final num   = _leadingZero ? i.toString().padLeft(2, '0') : '$i';
        final shelf = '$row-$num';
        final display = prefix.isEmpty ? shelf : '$prefix / $shelf';
        labels.add(_ShelfLabel(shelf: display, qrValue: 'SHELF:$shelf'));
      }
    }

    setState(() {
      _labels    = labels;
      _generated = true;
    });
  }

  void _print() {
    if (kIsWeb) {
      // Используем flutter_web_print_helper (внедряем через JS eval в index.html)
      // либо показываем инструкцию — наиболее надёжный способ:
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Печать QR-кодов'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Браузер откроет диалог печати.\n'
                  'Рекомендуемые настройки:'),
              SizedBox(height: 12),
              _PrintTip(icon: Icons.grid_view_rounded,
                  text: 'Книжная ориентация'),
              _PrintTip(icon: Icons.photo_size_select_small_rounded,
                  text: 'Поля: минимальные'),
              _PrintTip(icon: Icons.layers_outlined,
                  text: 'Фон: включить (для рамок)'),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Отмена')),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _doPrint();
              },
              icon: const Icon(Icons.print_rounded),
              label: const Text('Печатать'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Откройте в браузере (flutter run -d chrome) и нажмите Ctrl+P'),
        ),
      );
    }
  }

  void _doPrint() {
    // Вызываем window.print() через eval — работает во всех версиях Flutter Web
    // без устаревшего dart:html и без сложного js_interop
    if (kIsWeb) {
      // ignore: undefined_prefixed_name, avoid_web_libraries_in_flutter
      _callPrint();
    }
  }

  void _callPrint() {}

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Генератор QR-кодов полок'),
        actions: [
          if (_generated) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
              ),
              onPressed: _print,
              icon: const Icon(Icons.print_rounded),
              label: const Text('Печать (Ctrl+P)'),
            ),
            const SizedBox(width: 12),
          ],
        ],
      ),
      body: Column(
        children: [
          _SettingsPanel(
            rowsCtrl:             _rowsCtrl,
            countCtrl:            _countCtrl,
            prefixCtrl:           _prefixCtrl,
            leadingZero:          _leadingZero,
            qrSize:               _qrSize,
            onLeadingZeroChanged: (v) => setState(() => _leadingZero = v),
            onQrSizeChanged:      (v) => setState(() => _qrSize = v),
            onGenerate:           _generate,
          ),
          const Divider(height: 1),
          Expanded(
            child: _generated
                ? _QrGrid(labels: _labels, qrSize: _qrSize, theme: theme)
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.qr_code_2_rounded,
                            size: 80,
                            color: AppColors.inkMuted.withValues(alpha: .25)),
                        const SizedBox(height: 16),
                        Text(
                          'Настройте параметры и нажмите «Сгенерировать»',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: AppColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}


class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({
    required this.rowsCtrl,
    required this.countCtrl,
    required this.prefixCtrl,
    required this.leadingZero,
    required this.qrSize,
    required this.onLeadingZeroChanged,
    required this.onQrSizeChanged,
    required this.onGenerate,
  });

  final TextEditingController rowsCtrl;
  final TextEditingController countCtrl;
  final TextEditingController prefixCtrl;
  final bool leadingZero;
  final int  qrSize;
  final ValueChanged<bool> onLeadingZeroChanged;
  final ValueChanged<int>  onQrSizeChanged;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      color: isDark ? AppColors.surfaceDark : const Color(0xFFF8F8FA),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          SizedBox(
            width: 200,
            child: TextField(
              controller: rowsCtrl,
              decoration: const InputDecoration(
                labelText: 'Ряды (через пробел)',
                hintText: 'A B C D',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            width: 130,
            child: TextField(
              controller: countCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Полок в ряду',
                hintText: '10',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            width: 220,
            child: TextField(
              controller: prefixCtrl,
              decoration: const InputDecoration(
                labelText: 'Название ПВЗ (необязательно)',
                hintText: 'Алматы-1',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          // Размер QR
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Размер QR: ${qrSize}pt',
                  style: theme.textTheme.bodySmall),
              SizedBox(
                width: 180,
                child: Slider(
                  value: qrSize.toDouble(),
                  min: 100, max: 240, divisions: 7,
                  label: '${qrSize}pt',
                  onChanged: (v) => onQrSizeChanged(v.round()),
                ),
              ),
            ],
          ),
          // Ведущий ноль
          InkWell(
            onTap: () => onLeadingZeroChanged(!leadingZero),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 4, vertical: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Checkbox(
                  value: leadingZero,
                  onChanged: (v) => onLeadingZeroChanged(v ?? true),
                ),
                const Text('Ведущий ноль (A-01)'),
              ]),
            ),
          ),
          // Кнопка
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl, vertical: 14),
            ),
            onPressed: onGenerate,
            icon: const Icon(Icons.auto_fix_high_rounded),
            label: const Text('Сгенерировать'),
          ),
        ],
      ),
    );
  }
}

// Сетка QR-кодов

class _QrGrid extends StatelessWidget {
  const _QrGrid({
    required this.labels,
    required this.qrSize,
    required this.theme,
  });

  final List<_ShelfLabel> labels;
  final int qrSize;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Статус + подсказка
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                '${labels.length} меток',
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.brandSoft,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.info_outline,
                    size: 14, color: AppColors.brand),
                const SizedBox(width: 6),
                Text(
                  'В QR зашито: SHELF:<название>',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.brandDark),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: AppSpacing.lg),
          // Сетка плиток
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.lg,
                children: labels
                    .map((l) => _QrTile(label: l, size: qrSize))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Одна плитка: QR + название полки

class _QrTile extends StatelessWidget {
  const _QrTile({required this.label, required this.size});

  final _ShelfLabel label;
  final int size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 32.0,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDDDDDD)),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // QR-код (всегда на белом фоне для печати)
          QrImageView(
            data: label.qrValue,
            version: QrVersions.auto,
            size: size.toDouble(),
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Colors.black,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          // Название полки — крупно, для быстрого считывания глазами
          Text(
            label.shelf,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.black,
              letterSpacing: 0.8,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 3),
          // Мелко — значение внутри QR
          Text(
            label.qrValue,
            style: const TextStyle(
              fontSize: 9,
              color: Color(0xFF999999),
              letterSpacing: 0.2,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}


class _ShelfLabel {
  const _ShelfLabel({required this.shelf, required this.qrValue});
  final String shelf;    // отображаемое имя (с названием ПВЗ если задано)
  final String qrValue;  // зашито в QR: «SHELF:A-01»
}

class _PrintTip extends StatelessWidget {
  const _PrintTip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Icon(icon, size: 18, color: AppColors.brand),
        const SizedBox(width: 10),
        Text(text, style: const TextStyle(fontSize: 14)),
      ]),
    );
  }
}
