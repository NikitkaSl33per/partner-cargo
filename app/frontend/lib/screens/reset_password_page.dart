import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';
import 'login_page.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({
    required this.phone,
    this.initialCode,
    super.key,
  });

  final String phone;
  final String? initialCode;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _codeController.text = widget.initialCode ?? '';
  }

  Future<void> _resetPassword() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await ApiService().resetPassword(
        widget.phone,
        _codeController.text.trim(),
        _passwordController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Пароль обновлён. Войдите снова.')),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } catch (e) {
      if (mounted) setState(() => _error = ApiService.messageFromError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    return AuthScaffold(
      title: 'Новый пароль',
      subtitle: 'Введите код из SMS и придумайте новый пароль для ${widget.phone}',
      showBack: true,
      children: [
        AppTextField(
          controller: _codeController,
          label: 'Код из SMS',
          hint: '••••',
          icon: Icons.numbers_rounded,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          controller: _passwordController,
          label: 'Новый пароль',
          hint: 'Минимум 6 символов',
          icon: Icons.lock_outline_rounded,
          obscureText: _obscure,
          onSubmitted: (_) => _resetPassword(),
          suffix: IconButton(
            icon: Icon(
              _obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: inkMuted,
            ),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          InlineError(message: _error!),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: 'Сменить пароль',
          onPressed: _loading ? null : _resetPassword,
          isLoading: _loading,
          size: AppButtonSize.lg,
        ),
      ],
    );
  }
}
