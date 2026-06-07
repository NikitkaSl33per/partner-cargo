import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../models/news_model.dart';
import '../models/notification_item.dart';
import '../services/api_service.dart';
import '../theme/tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/app_logo.dart';
import '../widgets/section_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onGoToTracking});

  final VoidCallback? onGoToTracking;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<NewsItem>> _newsFuture;

  @override
  void initState() {
    super.initState();
    _newsFuture = ApiService.fetchNews();
  }

  Future<void> _refresh() async {
    setState(() => _newsFuture = ApiService.fetchNews());
    await _newsFuture;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.brand,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      const Expanded(child: AppLogo(withWordmark: true)),
                      _RoundIconButton(
                        icon: Icons.notifications_outlined,
                        onTap: () => _showNotificationsStub(context),
                      ),
                    ],
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: _HeroCard()
                      .animate()
                      .fadeIn(duration: 320.ms)
                      .moveY(begin: 8, end: 0),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                sliver: SliverToBoxAdapter(
                  child: _BentoGrid(
                    onTrack: widget.onGoToTracking,
                    onRates: () => _showRatesSheet(context),
                    onSupport: () => _showSupportSheet(context),
                    onReferral: () => _showReferralSheet(context),
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xxl,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: l10n.tr('newsTitle'),
                    subtitle: l10n.tr('newsSubtitle'),
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  AppSpacing.xxxl * 2,
                ),
                sliver: SliverToBoxAdapter(
                  child: FutureBuilder<List<NewsItem>>(
                    future: _newsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return _NewsShimmer();
                      }
                      if (snapshot.hasError) {
                        return _EmptyMessage(
                          icon: Icons.wifi_off_rounded,
                          text: l10n.tr('newsLoadError'),
                          color: inkMuted,
                        );
                      }
                      final news = snapshot.data ?? [];
                      if (news.isEmpty) {
                        return _EmptyMessage(
                          icon: Icons.article_outlined,
                          text: l10n.tr('newsEmpty'),
                          color: inkMuted,
                        );
                      }
                      return Column(
                        children: [
                          for (var i = 0; i < news.length; i++) ...[
                            if (i > 0) const SizedBox(height: AppSpacing.md),
                            _NewsCard(item: news[i])
                                .animate()
                                .fadeIn(
                                  duration: 320.ms,
                                  delay: (60 * i).ms,
                                )
                                .moveY(begin: 12, end: 0),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


void _showNotificationsStub(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => const _NotificationsSheet(),
  );
}

void _showRatesSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => const _RatesSheet(),
  );
}

void _showSupportSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => const _SupportSheet(),
  );
}

void _showReferralSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => const _ReferralSheet(),
  );
}


class _RatesSheet extends StatelessWidget {
  const _RatesSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final days = l10n.tr('ratesDays');
    final rows = [
      (l10n.tr('ratesCatLight'),    '3.0\$ / кг', days),
      (l10n.tr('ratesCatStandard'), '2.9\$ / кг', days),
      (l10n.tr('ratesCatHeavy'),    '2.8\$ / кг', days),
      (l10n.tr('ratesCatBulky'),    '2.7\$ / кг', days),
    ];

    return _SheetContainer(
      title: l10n.tr('ratesTitle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(children: [
              const Icon(Icons.info_outline, size: 16, color: AppColors.brand),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.tr('ratesUsdNote'),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.brandDark),
                ),
              ),
            ]),
          ),
          const SizedBox(height: AppSpacing.lg),
          ...rows.asMap().entries.map((e) {
            final (cat, price, days) = e.value;
            final isLast = e.key == rows.length - 1;
            return Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(children: [
                  Expanded(
                    flex: 5,
                    child: Text(cat,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w500)),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(price,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.brand,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(days,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.inkMuted),
                        textAlign: TextAlign.right),
                  ),
                ]),
              ),
              if (!isLast) const Divider(height: 1),
            ]);
          }),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _launchUrl('https://wa.me/77771290439'
                  '?text=Здравствуйте!%20Хочу%20узнать%20подробнее%20о%20тарифах.'),
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: Text(l10n.tr('ratesAskWhatsApp')),
            ),
          ),
        ],
      ),
    );
  }
}


class _SupportSheet extends StatelessWidget {
  const _SupportSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contacts = [
      (
        icon: Icons.phone_outlined,
        label: l10n.tr('supportCall'),
        sub: '+7 777 129-04-39',
        color: const Color(0xFF22C55E),
        url: 'tel:+77771290439',
      ),
      (
        icon: Icons.chat_bubble_outline,
        label: 'WhatsApp',
        sub: l10n.tr('supportChat247'),
        color: const Color(0xFF25D366),
        url: 'https://wa.me/77771290439',
      ),
      (
        icon: Icons.send_outlined,
        label: l10n.tr('supportTelegram'),
        sub: '@partnercargo_bot',
        color: const Color(0xFF2AABEE),
        url: 'https://t.me/partnercargo_bot',
      ),
      (
        icon: Icons.email_outlined,
        label: 'Email',
        sub: 'info@partnercargo.kz',
        color: AppColors.brand,
        url: 'mailto:info@partnercargo.kz',
      ),
    ];

    return _SheetContainer(
      title: l10n.tr('supportTitle'),
      child: Column(
        children: contacts.map((c) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => _launchUrl(c.url),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.borderDark
                          : AppColors.border,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(c.icon, color: c.color, size: 22),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.label,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(c.sub,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.inkMuted)),
                      ],
                    ),
                    const Spacer(),
                    const Icon(Icons.arrow_forward_ios_rounded,
                        size: 14, color: AppColors.inkMuted),
                  ]),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}


class _ReferralSheet extends StatefulWidget {
  const _ReferralSheet();
  @override
  State<_ReferralSheet> createState() => _ReferralSheetState();
}

class _ReferralSheetState extends State<_ReferralSheet> {
  static const _code = 'CARGO2026';
  bool _copied = false;

  void _copy() {
    Clipboard.setData(const ClipboardData(text: _code));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2),
        () { if (mounted) setState(() => _copied = false); });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return _SheetContainer(
      title: l10n.tr('referralTitle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Promo banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.brand, AppColors.brandDark],
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.card_giftcard_rounded,
                    color: Colors.white, size: 32),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.tr('referralHeadline'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.tr('referralBody'),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          Text(l10n.tr('referralYourCode'),
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: AppColors.inkMuted)),
          const SizedBox(height: AppSpacing.sm),

          // Code box
          GestureDetector(
            onTap: _copy,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              decoration: BoxDecoration(
                color: _copied
                    ? AppColors.successSoft
                    : (theme.brightness == Brightness.dark
                        ? AppColors.surfaceAltDark
                        : AppColors.surfaceAlt),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                    color: _copied ? AppColors.success : AppColors.brand,
                    width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _code,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                      color: _copied ? AppColors.success : AppColors.brand,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _copied
                        ? const Icon(Icons.check_circle_rounded,
                            key: ValueKey('check'), color: AppColors.success)
                        : const Icon(Icons.copy_rounded,
                            key: ValueKey('copy'), color: AppColors.brand),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          Text(
            _copied ? l10n.tr('referralCopied') : l10n.tr('referralTapToCopy'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: _copied ? AppColors.success : AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                _launchUrl(
                  'https://wa.me/?text='
                  'Попробуй%20Partner%20Cargo%20—%20доставка%20из%20Китая%20в%20Казахстан!'
                  '%20Используй%20мой%20код%20$_code%20и%20получи%20скидку%2010%%20на%20первый%20заказ.',
                );
              },
              icon: const Icon(Icons.share_outlined, size: 18),
              label: Text(l10n.tr('referralShare')),
            ),
          ),
        ],
      ),
    );
  }
}


Future<void> _launchUrl(String url) async {
  final uri = Uri.parse(url);
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    }
  } catch (_) {
    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {}
  }
}

class _SheetContainer extends StatelessWidget {
  const _SheetContainer({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? AppColors.borderDark
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.lg),
            child,
          ],
        ),
      ),
    );
  }
}

// Existing widgets (unchanged)

class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.brand, AppColors.brandDark],
      ),
      shadows: [
        BoxShadow(
          color: AppColors.brand.withValues(alpha: 0.28),
          blurRadius: 28,
          offset: const Offset(0, 14),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  l10n.tr('heroBadge'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.tr('heroTitle'),
            style: theme.textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.15,
              letterSpacing: -0.5,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              _heroStat(l10n.tr('heroDeliveryDays'), l10n.tr('heroDeliveryLabel')),
              const SizedBox(width: AppSpacing.xl),
              _heroStat(l10n.tr('heroCities'), l10n.tr('heroCitiesLabel')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4)),
        Text(label,
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
      ],
    );
  }
}

class _BentoGrid extends StatelessWidget {
  const _BentoGrid({
    this.onTrack,
    this.onRates,
    this.onSupport,
    this.onReferral,
  });

  final VoidCallback? onTrack;
  final VoidCallback? onRates;
  final VoidCallback? onSupport;
  final VoidCallback? onReferral;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tiles = [
      _BentoTile(
        icon: Icons.local_shipping_rounded,
        title: l10n.tr('bentoTrack'),
        subtitle: l10n.tr('bentoTrackSub'),
        tone: _BentoTone.brand,
        onTap: onTrack,
      ),
      _BentoTile(
        icon: Icons.calculate_outlined,
        title: l10n.tr('bentoRates'),
        subtitle: l10n.tr('bentoRatesSub'),
        tone: _BentoTone.success,
        onTap: onRates,
      ),
      _BentoTile(
        icon: Icons.support_agent_rounded,
        title: l10n.tr('bentoSupport'),
        subtitle: l10n.tr('bentoSupportSub'),
        tone: _BentoTone.warning,
        onTap: onSupport,
      ),
      _BentoTile(
        icon: Icons.card_giftcard_rounded,
        title: l10n.tr('bentoReferral'),
        subtitle: l10n.tr('bentoReferralSub'),
        tone: _BentoTone.info,
        onTap: onReferral,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, index) {
        return tiles[index]
            .animate()
            .fadeIn(delay: (80 * index).ms, duration: 320.ms)
            .moveY(begin: 8, end: 0);
      },
    );
  }
}

enum _BentoTone { brand, success, warning, info }

class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tone,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final _BentoTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;

    final (Color bg, Color fg) = switch (tone) {
      _BentoTone.brand   => (AppColors.brandSoft, AppColors.brandDark),
      _BentoTone.success => (AppColors.successSoft, const Color(0xFF0F8043)),
      _BentoTone.warning => (AppColors.warningSoft, const Color(0xFFB45309)),
      _BentoTone.info    => (AppColors.infoSoft, const Color(0xFF1D4ED8)),
    };

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: fg, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(color: inkMuted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _NewsCard extends StatelessWidget {
  const _NewsCard({required this.item});
  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;
    final lang =
        Localizations.localeOf(context).languageCode;

    final hasImage = item.image.isNotEmpty;

    return AppCard(
      onTap: () {},
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasImage)
              SizedBox(
                height: 180,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: item.image,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: isDark
                        ? AppColors.surfaceAltDark
                        : AppColors.surfaceAlt,
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: isDark
                        ? AppColors.surfaceAltDark
                        : AppColors.surfaceAlt,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.date,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.brand,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(item.localizedTitle(lang),
                      style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600, height: 1.2)),
                  const SizedBox(height: 6),
                  Text(item.localizedContent(lang),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: inkMuted, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewsShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: List.generate(2, (i) {
        return Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.md),
          child: Shimmer.fromColors(
            baseColor:
                isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
            highlightColor: isDark ? AppColors.surfaceDark : Colors.white,
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isDark ? AppColors.surfaceDark : AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.border,
              width: 0.7,
            ),
            boxShadow: AppShadows.sharp,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20),
        ),
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({
    required this.icon,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 36, color: color),
          const SizedBox(height: AppSpacing.sm),
          Text(text, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}


class _NotificationsSheet extends StatefulWidget {
  const _NotificationsSheet();

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  late Future<List<NotificationItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<NotificationItem>> _load() async {
    final raw = await ApiService.getNotifications();
    return raw
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _markAll() async {
    try {
      await ApiService.markAllNotificationsRead();
      setState(() => _future = _load());
    } catch (_) {}
  }

  Future<void> _tap(NotificationItem n) async {
    if (!n.isRead) {
      try {
        await ApiService.markNotificationRead(n.id);
      } catch (_) {}
    }
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;
    final l10n = AppLocalizations.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: AppSpacing.xl,
              right: AppSpacing.xl,
              top: AppSpacing.md,
              bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: inkMuted.withValues(alpha: .4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      l10n.tr('notificationsTitle'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _markAll,
                      icon: const Icon(Icons.done_all, size: 18),
                      label: Text(l10n.tr('notificationsMarkAll')),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Expanded(
                  child: FutureBuilder<List<NotificationItem>>(
                    future: _future,
                    builder: (_, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return _EmptyMessage(
                          icon: Icons.wifi_off_rounded,
                          text: l10n.tr('notificationsLoadError'),
                          color: inkMuted,
                        );
                      }
                      final items = snapshot.data ?? [];
                      if (items.isEmpty) {
                        return _EmptyMessage(
                          icon: Icons.notifications_none_rounded,
                          text: l10n.tr('notificationsEmpty'),
                          color: inkMuted,
                        );
                      }
                      return ListView.separated(
                        controller: scrollCtrl,
                        itemCount: items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (_, i) => _NotificationTile(
                          item: items[i],
                          onTap: () => _tap(items[i]),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  IconData get _icon {
    switch (item.kind) {
      case 'parcel_accepted':
        return Icons.inventory_2_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  String _two(int v) => v < 10 ? '0$v' : '$v';

  String _formatDate(DateTime d) {
    final l = d.toLocal();
    return '${l.year}-${_two(l.month)}-${_two(l.day)} '
        '${_two(l.hour)}:${_two(l.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMuted;
    final tileColor = item.isRead
        ? (isDark ? AppColors.surfaceDark : AppColors.surface)
        : AppColors.brand.withValues(alpha: .07);

    return Material(
      color: tileColor,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(_icon, color: AppColors.brand, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (!item.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.brand,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: inkMuted, height: 1.35),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDate(item.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: inkMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
