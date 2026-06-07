import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';
import 'forgot_password_page.dart';
import 'main_page.dart';
import 'register_page.dart';
import 'worker/worker_dashboard.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await ApiService().login(
        _phoneController.text.trim(),
        _passwordController.text.trim(),
      );

      if (!mounted) return;

      final profile = await ApiService().getUserProfile();
      final role = (profile['role'] as String?) ?? 'user';

      if (!mounted) return;
      // В мобильном клиенте админы видят обычный пользовательский интерфейс.
      // Админ-панель — только через web-сборку (lib/main_admin.dart).
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => role == 'worker'
              ? const WorkerDashboard()
              : const MainPage(),
        ),
      );
    } catch (e) {
      setState(() => _error = ApiService.messageFromError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    return AuthScaffold(
      title: l10n.welcome,
      subtitle: l10n.enterCredentials,
      children: [
        AppTextField(
          controller: _phoneController,
          label: 'Телефон',
          hint: '+77001234567',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          controller: _passwordController,
          label: l10n.password,
          hint: '••••••••',
          icon: Icons.lock_outline_rounded,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _login(),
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
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ForgotPasswordPage()),
            ),
            child: Text(l10n.forgotPassword),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          InlineError(message: _error!),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: l10n.signIn,
          onPressed: _loading ? null : _login,
          isLoading: _loading,
          size: AppButtonSize.lg,
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.noAccount,
              style: theme.textTheme.bodyMedium?.copyWith(color: inkMuted),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterPage()),
              ),
              child: Text(
                l10n.register,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.brand,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
