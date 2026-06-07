import 'package:flutter/material.dart';

import '../screens/admin_panel.dart';
import '../screens/shelf_qr_screen.dart';
import '../services/api_service.dart';
import 'admin_theme.dart';

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.builder,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Widget Function() builder;
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  String? _username;

  static final List<_NavItem> _items = [
    _NavItem(
      icon: Icons.space_dashboard_outlined,
      label: 'Дашборд',
      subtitle: 'Сводка по системе',
      builder: () => const DashboardTab(),
    ),
    _NavItem(
      icon: Icons.inventory_2_outlined,
      label: 'Посылки',
      subtitle: 'Управление заказами',
      builder: () => const ParcelsTab(),
    ),
    _NavItem(
      icon: Icons.flight_takeoff_outlined,
      label: 'Рейсы',
      subtitle: 'Авиарейсы и грузы',
      builder: () => const ShipmentsTab(),
    ),
    _NavItem(
      icon: Icons.people_alt_outlined,
      label: 'Клиенты',
      subtitle: 'База пользователей',
      builder: () => const UsersTab(),
    ),
    _NavItem(
      icon: Icons.badge_outlined,
      label: 'Сотрудники',
      subtitle: 'Команда и роли',
      builder: () => const WorkersTab(),
    ),
    _NavItem(
      icon: Icons.location_on_outlined,
      label: 'Пункты',
      subtitle: 'Пункты выдачи',
      builder: () => const PickupPointsTab(),
    ),
    _NavItem(
      icon: Icons.campaign_outlined,
      label: 'Новости',
      subtitle: 'Рассылка и баннеры',
      builder: () => const NewsTab(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final p = await ApiService().getUserProfile();
      if (!mounted) return;
      setState(() => _username = p['username'] as String?);
    } catch (_) {}
  }

  Future<void> _logout() async {
    await ApiService.storage.delete(key: 'token');
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 1024;
    final current = _items[_index];

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopBar(
          title: current.label,
          subtitle: current.subtitle,
          username: _username,
          onShelfQr: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ShelfQrScreen()),
          ),
          onLogout: _logout,
        ),
        const Divider(height: 1),
        Expanded(
          child: Container(
            color: AdminColors.bg,
            child: current.builder(),
          ),
        ),
      ],
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(
              items: _items,
              activeIndex: _index,
              onSelect: (i) => setState(() => _index = i),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ],
        ),
      );
    }

    return Scaffold(
      drawer: Drawer(
        backgroundColor: AdminColors.sidebar,
        child: _Sidebar(
          items: _items,
          activeIndex: _index,
          onSelect: (i) {
            setState(() => _index = i);
            Navigator.of(context).maybePop();
          },
        ),
      ),
      body: content,
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.activeIndex,
    required this.onSelect,
  });

  final List<_NavItem> items;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 264,
      color: AdminColors.sidebar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _BrandHeader(),
            const SizedBox(height: AdminSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AdminSpacing.md,
                vertical: AdminSpacing.xs,
              ),
              child: Text(
                'НАВИГАЦИЯ',
                style: TextStyle(
                  color: AdminColors.inkSubtle,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: AdminSpacing.sm,
                  vertical: AdminSpacing.xs,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) => _NavTile(
                  item: items[i],
                  active: i == activeIndex,
                  onTap: () => onSelect(i),
                ),
              ),
            ),
            const _SidebarFooter(),
          ],
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AdminSpacing.lg,
        AdminSpacing.xl,
        AdminSpacing.lg,
        AdminSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: AdminColors.gradient,
              borderRadius: BorderRadius.circular(AdminRadius.md),
              boxShadow: [
                BoxShadow(
                  color: AdminColors.brand.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.bolt_rounded,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Partner Cargo',
                  style: TextStyle(
                    color: AdminColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Admin Console',
                  style: TextStyle(
                    color: AdminColors.inkMuted,
                    fontSize: 11.5,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: active ? AdminColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(AdminRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AdminRadius.md),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AdminSpacing.md,
              vertical: AdminSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              border: Border.all(
                color: active ? AdminColors.border : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: active
                        ? AdminColors.brand.withValues(alpha: 0.18)
                        : AdminColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(AdminRadius.sm),
                  ),
                  child: Icon(
                    item.icon,
                    size: 18,
                    color:
                        active ? AdminColors.brand : AdminColors.inkMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: active ? AdminColors.ink : AdminColors.inkMuted,
                      fontWeight:
                          active ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (active)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AdminColors.brand,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarFooter extends StatelessWidget {
  const _SidebarFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(AdminSpacing.md),
      padding: const EdgeInsets.all(AdminSpacing.md),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(AdminRadius.md),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline,
              color: AdminColors.warning, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Партнёрская консоль v1.0',
              style: TextStyle(
                color: AdminColors.inkMuted,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.subtitle,
    required this.username,
    required this.onShelfQr,
    required this.onLogout,
  });

  final String title;
  final String subtitle;
  final String? username;
  final VoidCallback onShelfQr;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.of(context).size.width < 1024;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminSpacing.xl,
        vertical: AdminSpacing.lg,
      ),
      color: AdminColors.bg,
      child: Row(
        children: [
          if (isNarrow)
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu, color: AdminColors.ink),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AdminColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AdminColors.inkMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Генератор QR полок',
            icon: const Icon(Icons.qr_code_2_rounded,
                color: AdminColors.ink),
            onPressed: onShelfQr,
          ),
          const SizedBox(width: 8),
          _UserChip(username: username, onLogout: onLogout),
        ],
      ),
    );
  }
}

class _UserChip extends StatelessWidget {
  const _UserChip({required this.username, required this.onLogout});

  final String? username;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final initial =
        (username == null || username!.isEmpty) ? 'A' : username![0].toUpperCase();
    return PopupMenuButton<String>(
      tooltip: 'Аккаунт',
      offset: const Offset(0, 44),
      color: AdminColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AdminRadius.md),
        side: const BorderSide(color: AdminColors.border),
      ),
      onSelected: (v) {
        if (v == 'logout') onLogout();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                username ?? 'Администратор',
                style: const TextStyle(
                  color: AdminColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Роль: admin',
                style:
                    TextStyle(color: AdminColors.inkMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, color: AdminColors.danger, size: 18),
              SizedBox(width: 10),
              Text('Выйти', style: TextStyle(color: AdminColors.ink)),
            ],
          ),
        ),
      ],
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: AdminColors.surface,
          borderRadius: BorderRadius.circular(AdminRadius.md),
          border: Border.all(color: AdminColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: AdminColors.gradient,
                borderRadius: BorderRadius.circular(AdminRadius.sm),
              ),
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                username ?? 'Администратор',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AdminColors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down,
                color: AdminColors.inkMuted, size: 18),
          ],
        ),
      ),
    );
  }
}
