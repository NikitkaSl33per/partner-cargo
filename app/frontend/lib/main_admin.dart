import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admin/admin_shell.dart';
import 'admin/admin_theme.dart';
import 'l10n/app_localizations.dart';
import 'main.dart' show localeNotifier;
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final langCode = prefs.getString('app_locale') ?? 'ru';
  localeNotifier.value = Locale(langCode);
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: localeNotifier,
      builder: (context, locale, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Partner Cargo — Admin Console',
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ru'), Locale('kk'), Locale('en')],
          theme: AdminTheme.build(),
          themeMode: ThemeMode.dark,
          home: const _AdminSplash(),
          routes: {
            '/login': (context) => const _AdminLoginPage(),
            '/admin': (context) => const AdminShell(),
          },
        );
      },
    );
  }
}


class _AdminSplash extends StatefulWidget {
  const _AdminSplash();

  @override
  State<_AdminSplash> createState() => _AdminSplashState();
}

class _AdminSplashState extends State<_AdminSplash> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await ApiService.isLoggedIn();
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    if (!loggedIn) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    try {
      final profile = await ApiService().getUserProfile();
      final role = (profile['role'] as String?) ?? 'user';
      if (!mounted) return;
      if (role == 'admin') {
        Navigator.pushReplacementNamed(context, '/admin');
      } else {
        await ApiService.storage.delete(key: 'token');
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (_) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: AdminColors.gradient,
                borderRadius: BorderRadius.circular(AdminRadius.lg),
                boxShadow: [
                  BoxShadow(
                    color: AdminColors.brand.withValues(alpha: 0.4),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(Icons.bolt_rounded,
                  color: Colors.white, size: 36),
            ).animate().fadeIn(duration: 400.ms).scale(
                  begin: const Offset(0.85, 0.85),
                  end: const Offset(1, 1),
                  duration: 500.ms,
                  curve: Curves.easeOutBack,
                ),
            const SizedBox(height: AdminSpacing.xl),
            const Text(
              'Admin Console',
              style: TextStyle(
                color: AdminColors.ink,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ).animate().fadeIn(delay: 150.ms, duration: 350.ms),
            const SizedBox(height: AdminSpacing.xs),
            const Text(
              'Partner Cargo',
              style: TextStyle(color: AdminColors.inkMuted, fontSize: 13),
            ).animate().fadeIn(delay: 250.ms, duration: 350.ms),
            const SizedBox(height: AdminSpacing.xxl),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AdminColors.brand,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _AdminLoginPage extends StatefulWidget {
  const _AdminLoginPage();

  @override
  State<_AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<_AdminLoginPage> {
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

      if (role != 'admin') {
        await ApiService.storage.delete(key: 'token');
        setState(() => _error = 'Этот аккаунт не является администратором.');
        return;
      }
      Navigator.of(context).pushNamedAndRemoveUntil('/admin', (_) => false);
    } catch (e) {
      setState(() => _error = ApiService.messageFromError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AdminSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _LoginCard(
                phoneController: _phoneController,
                passwordController: _passwordController,
                loading: _loading,
                obscure: _obscure,
                error: _error,
                onToggleObscure: () => setState(() => _obscure = !_obscure),
                onSubmit: _login,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.phoneController,
    required this.passwordController,
    required this.loading,
    required this.obscure,
    required this.error,
    required this.onToggleObscure,
    required this.onSubmit,
  });

  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final bool loading;
  final bool obscure;
  final String? error;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AdminSpacing.xl + 4),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(AdminRadius.xl),
        border: Border.all(color: AdminColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AdminColors.gradient,
                  borderRadius: BorderRadius.circular(AdminRadius.md),
                  boxShadow: [
                    BoxShadow(
                      color: AdminColors.brand.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.bolt_rounded,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Partner Cargo',
                      style: TextStyle(
                          color: AdminColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          height: 1.1)),
                  SizedBox(height: 2),
                  Text('Admin Console',
                      style: TextStyle(
                          color: AdminColors.inkMuted,
                          fontSize: 12,
                          letterSpacing: 0.3)),
                ],
              ),
            ],
          ),
          const SizedBox(height: AdminSpacing.xl),
          const Text(
            'Вход для администраторов',
            style: TextStyle(
              color: AdminColors.ink,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Доступ только для пользователей с ролью admin.',
            style: TextStyle(color: AdminColors.inkMuted, fontSize: 13),
          ),
          const SizedBox(height: AdminSpacing.xl),
          _Field(
            controller: phoneController,
            label: 'Телефон',
            hint: '+77001234567',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: AdminSpacing.lg),
          _Field(
            controller: passwordController,
            label: 'Пароль',
            hint: '••••••••',
            icon: Icons.lock_outline_rounded,
            obscure: obscure,
            onSubmitted: (_) => onSubmit(),
            suffix: IconButton(
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: AdminColors.inkMuted,
              ),
              onPressed: onToggleObscure,
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: AdminSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AdminSpacing.md, vertical: AdminSpacing.sm + 2),
              decoration: BoxDecoration(
                color: AdminColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AdminRadius.md),
                border: Border.all(
                    color: AdminColors.danger.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AdminColors.danger, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      error!,
                      style: const TextStyle(
                          color: AdminColors.ink, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AdminSpacing.xl),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: loading ? null : onSubmit,
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Войти в админку',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AdminColors.inkMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          onSubmitted: onSubmitted,
          style: const TextStyle(color: AdminColors.ink),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 18, color: AdminColors.inkMuted),
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }
}
