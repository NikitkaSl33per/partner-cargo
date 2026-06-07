import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../l10n/app_localizations.dart';
import '../main.dart' show setLocale;
import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/section_header.dart';
import '../widgets/settings_tile.dart';
import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? _userData;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await ApiService().getUserProfile();
      if (!mounted) return;
      setState(() {
        _userData = data;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      final message = ApiService.messageFromError(e);
      if (message.contains('Войдите') || message.contains('Сессия истекла')) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    }
  }

  void _copy(String text, AppLocalizations l10n) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.copied)),
    );
  }

  String _initials() {
    final name = _userData?['username'] as String?;
    if (name == null || name.isEmpty) return '?';
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.xxxl * 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.profile, style: theme.textTheme.displayMedium),
                    const SizedBox(height: AppSpacing.lg),
                    _userHero(theme, inkMuted)
                        .animate()
                        .fadeIn(duration: 320.ms)
                        .moveY(begin: 8, end: 0),
                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(title: l10n.language),
                    _languageSwitcher(theme, isDark, l10n),
                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(title: l10n.warehouseAddresses),
                    _addressCard(l10n.tr('addressMain'),
                        isMain: true, l10n: l10n),
                    const SizedBox(height: AppSpacing.sm),
                    _addressCard(l10n.tr('addressCat1'), l10n: l10n),
                    const SizedBox(height: AppSpacing.sm),
                    _addressCard(l10n.tr('addressCat2'), l10n: l10n),
                    const SizedBox(height: AppSpacing.sm),
                    _addressCard(l10n.tr('addressCat3'), l10n: l10n),
                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(title: l10n.tr('account')),
                    SettingsGroup(
                      children: [
                        SettingsTile(
                          icon: Icons.lock_outline_rounded,
                          title: l10n.changePassword,
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/change-password',
                          ),
                        ),
                        SettingsTile(
                          icon: Icons.logout_rounded,
                          title: l10n.logout,
                          destructive: true,
                          iconColor: AppColors.danger,
                          onTap: () async => ApiService.logout(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _userHero(ThemeData theme, Color inkMuted) {
    final name = _userData?['username'] ?? '—';
    final phone = (_userData?['phone'] as String?) ?? '';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.brand, AppColors.brandDark],
              ),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brand.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.phone_outlined,
                        size: 13, color: inkMuted),
                    const SizedBox(width: 4),
                    Text(
                      phone.isNotEmpty ? phone : '—',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: inkMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _languageSwitcher(
    ThemeData theme,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final currentLang = Localizations.localeOf(context).languageCode;
    const langs = [
      ('ru', 'RU', 'Русский'),
      ('kk', 'KZ', 'Қазақша'),
      ('en', 'EN', 'English'),
    ];

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: langs.map((lang) {
          final code = lang.$1;
          final shortName = lang.$2;
          final name = lang.$3;
          final isSelected = currentLang == code;
          return Expanded(
            child: GestureDetector(
              onTap: () async {
                if (!isSelected) await setLocale(Locale(code));
              },
              child: AnimatedContainer(
                duration: AppDurations.base,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.brand : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      shortName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 11,
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.85)
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _addressCard(
    String address, {
    bool isMain = false,
    required AppLocalizations l10n,
  }) {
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
              color: isMain
                  ? AppColors.brandSoft
                  : AppColors.brandSoft.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            alignment: Alignment.center,
            child: Icon(
              isMain ? Icons.home_rounded : Icons.location_on_outlined,
              color: AppColors.brandDark,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              address,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 18),
            color: AppColors.brand,
            onPressed: () => _copy(address, l10n),
          ),
        ],
      ),
    );
  }
}
