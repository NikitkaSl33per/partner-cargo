import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/auth_scaffold.dart';
import 'main_page.dart';

class VerifyPhonePage extends StatefulWidget {
  const VerifyPhonePage({super.key, required this.phone});

  final String phone;

  @override
  State<VerifyPhonePage> createState() => _VerifyPhonePageState();
}

class _VerifyPhonePageState extends State<VerifyPhonePage> {
  final List<TextEditingController> _cells =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _loading = false;
  String? _error;

  String? _botUsername;
  bool _botInfoLoaded = false;

  static const _resendCooldown = 60;
  int _secondsLeft = _resendCooldown;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _loadBotInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  Future<void> _loadBotInfo() async {
    try {
      final info = await ApiService().getBotInfo();
      if (!mounted) return;
      setState(() {
        _botUsername = info['bot_username'] as String?;
        _botInfoLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _botInfoLoaded = true);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendCooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _cells) { c.dispose(); }
    for (final f in _focusNodes) { f.dispose(); }
    super.dispose();
  }

  String get _fullCode => _cells.map((c) => c.text).join();

  void _onCellChanged(int index, String value) {
    if (value.length > 1) {
      // Вставка из буфера
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (int i = 0; i < 6 && i < digits.length; i++) {
        _cells[i].text = digits[i];
      }
      final next = digits.length < 6 ? digits.length : 5;
      _focusNodes[next].requestFocus();
    } else if (value.length == 1) {
      if (index < 5) _focusNodes[index + 1].requestFocus();
    }
    setState(() => _error = null);
    if (_fullCode.length == 6) _verify();
  }

  void _onKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _cells[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
      _cells[index - 1].clear();
    }
  }

  Future<void> _verify() async {
    final code = _fullCode;
    if (code.length < 6) {
      setState(() => _error = 'Введите все 6 цифр кода.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ApiService().verifyPhone(widget.phone, code);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainPage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.messageFromError(e);
        _loading = false;
        for (final c in _cells) { c.clear(); }
        _focusNodes[0].requestFocus();
      });
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    try {
      await ApiService().resendVerificationCode(widget.phone);
      _startTimer();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Код отправлен повторно')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ApiService.messageFromError(e)),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _openTelegram() async {
    if (_botUsername == null) return;
    // Очищаем телефон до цифр для передачи в deep link
    final digits = widget.phone.replaceAll(RegExp(r'\D'), '');
    final url = Uri.parse('https://t.me/$_botUsername?start=$digits');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  String _maskedPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 11) return phone;
    return '+7 (${digits.substring(1, 4)}) ***-**-${digits.substring(9)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;
    final hasTelegram = _botInfoLoaded && _botUsername != null;

    return AuthScaffold(
      title: 'Подтверждение',
      subtitle:
          'Код придёт в Telegram на номер\n${_maskedPhone(widget.phone)}',
      showBack: false,
      children: [
        if (hasTelegram) ...[
          _StepCard(
            step: '1',
            title: 'Откройте Telegram-бота',
            subtitle: 'Нажмите кнопку — бот пришлёт вам код',
            color: AppColors.brand,
            child: AppButton(
              label: 'Открыть @$_botUsername',
              icon: Icons.telegram,
              onPressed: _openTelegram,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.md,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _StepCard(
            step: '2',
            title: 'Введите код из Telegram',
            subtitle: 'Код состоит из 6 цифр',
            color: AppColors.success,
            child: _codeInput(theme, isDark),
          ),
        ] else ...[
          // Нет Telegram-бота — просто поле ввода
          const SizedBox(height: AppSpacing.lg),
          _codeInput(theme, isDark),
        ],

        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          InlineError(message: _error!),
        ],
        const SizedBox(height: AppSpacing.xl),

        AppButton(
          label: _loading ? 'Проверяем…' : 'Подтвердить',
          icon: Icons.verified_rounded,
          onPressed: _loading ? null : _verify,
          isLoading: _loading,
          size: AppButtonSize.lg,
        ),
        const SizedBox(height: AppSpacing.xl),

        Center(
          child: _secondsLeft > 0
              ? Text(
                  'Отправить повторно через $_secondsLeft с',
                  style: theme.textTheme.bodySmall?.copyWith(color: inkMuted),
                )
              : GestureDetector(
                  onTap: _resend,
                  child: Text(
                    'Отправить код повторно',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.brand,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _codeInput(ThemeData theme, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: SizedBox(
            width: 44,
            height: 56,
            child: KeyboardListener(
              focusNode: FocusNode(),
              onKeyEvent: (e) => _onKeyEvent(i, e),
              child: TextField(
                controller: _cells[i],
                focusNode: _focusNodes[i],
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
                onChanged: (v) => _onCellChanged(i, v),
                decoration: InputDecoration(
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(
                      color: _error != null
                          ? AppColors.danger
                          : isDark
                              ? AppColors.borderDark
                              : AppColors.border,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(
                      color: _error != null ? AppColors.danger : AppColors.brand,
                      width: 2,
                    ),
                  ),
                  filled: true,
                  fillColor: isDark
                      ? AppColors.surfaceDark
                      : const Color(0xFFF8F8FA),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}


class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.child,
  });

  final String step;
  final String title;
  final String subtitle;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  step,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    Text(subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.brightness == Brightness.dark
                              ? AppColors.inkMutedDark
                              : AppColors.inkMuted,
                        )),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
