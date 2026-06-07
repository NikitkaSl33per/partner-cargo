import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'screens/change_password_page.dart';
import 'screens/login_page.dart';
import 'screens/main_page.dart';
import 'screens/worker/worker_dashboard.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';
import 'widgets/app_logo.dart';

ValueNotifier<Locale> localeNotifier = ValueNotifier<Locale>(
  const Locale('ru'),
);

Future<void> setLocale(Locale locale) async {
  localeNotifier.value = locale;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('app_locale', locale.languageCode);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final langCode = prefs.getString('app_locale') ?? 'ru';
  localeNotifier = ValueNotifier<Locale>(Locale(langCode));
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: localeNotifier,
      builder: (context, locale, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Partner Cargo',
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ru'), Locale('kk'), Locale('en')],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.system,
          home: const SplashScreen(),
          routes: {
            '/login': (context) => const LoginPage(),
            '/main': (context) => const MainPage(),
            '/worker': (context) => const WorkerDashboard(),
            '/change-password': (context) => const ChangePasswordPage(),
          },
        );
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await ApiService.isLoggedIn();
    await Future.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;

    if (loggedIn) {
      try {
        final profile = await ApiService().getUserProfile();
        final role = (profile['role'] as String?) ?? 'user';
        if (!mounted) return;
        if (role == 'worker') {
          Navigator.pushReplacementNamed(context, '/worker');
        } else {
          // Админы в мобильном клиенте видят обычный пользовательский интерфейс.
          // Админ-панель доступна только через web-сборку (lib/main_admin.dart).
          Navigator.pushReplacementNamed(context, '/main');
        }
      } catch (_) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/login');
      }
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppLogo(size: 84)
                .animate()
                .fadeIn(duration: 500.ms, curve: Curves.easeOut)
                .scale(
                  begin: const Offset(0.85, 0.85),
                  end: const Offset(1, 1),
                  duration: 600.ms,
                  curve: Curves.easeOutBack,
                ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Partner Cargo',
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Доставка из Китая в Казахстан',
              style: theme.textTheme.bodyMedium?.copyWith(color: inkMuted),
            ).animate().fadeIn(delay: 320.ms, duration: 400.ms),
            const SizedBox(height: AppSpacing.xxxl),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.6),
            ).animate().fadeIn(delay: 500.ms),
          ],
        ),
      ),
    );
  }
}
