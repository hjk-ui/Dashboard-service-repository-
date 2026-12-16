import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/app_colors.dart';
import '../models/email_model.dart';
import '../providers/dashboard_provider.dart';
import '../providers/gmail_provider.dart';
import '../providers/ui_provider.dart';
import '../providers/spotify_provider.dart';
import '../widgets/activity_timeline.dart';
import '../widgets/inbox_card.dart';
import '../widgets/music_card.dart';
import '../widgets/profile_view.dart';
import '../widgets/services_hub.dart';
import '../widgets/transport_card.dart';
import '../widgets/weather_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});
  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(weatherProvider);
    await Future.wait([
      ref.read(weatherProvider.future).then<void>((_) {}, onError: (_) {}),
      ref.read(gmailProvider.notifier).refresh(),
      ref.read(spotifyProvider.notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(navigationProvider);
    final gmail = ref.watch(gmailProvider);
    final weather = ref.watch(weatherProvider);
    final emails = gmail.asData?.value?.messages ?? const <EmailModel>[];
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 420;
    final wide = width >= 860;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const sectionNames = ['Home', 'Services', 'Activity', 'Profile'];
    return Scaffold(
      extendBody: true,
      appBar: _GradientHairlineAppBar(
        label: tab == 0 ? 'dailyhub' : 'dailyhub · ${sectionNames[tab]}',
        isLight: !dark,
        hasNotification: emails.any((e) => e.isUnread),
        onNotifications: () => ref.read(navigationProvider.notifier).select(2),
        onToggleTheme: () => ref.read(themeModeProvider.notifier).toggle(),
      ),
      body: Stack(
        children: [
          if (dark)
            Positioned(
              top: -120,
              left: -60,
              right: -60,
              height: 420,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.3),
                      radius: 0.95,
                      colors: [
                        const Color(0xFF3E72F2).withValues(alpha: .22),
                        const Color(0xFF1F3B82).withValues(alpha: .08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              if (wide)
                _SideRail(
                  selected: tab,
                  onSelect: ref.read(navigationProvider.notifier).select,
                ),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: RefreshIndicator(
                    onRefresh: () => _refresh(ref),
                    child: CustomScrollView(
                      key: ValueKey(tab),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: wide ? 1080 : 720,
                              ),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  compact ? 14 : 28,
                                  18,
                                  compact ? 14 : 28,
                                  wide ? 32 : 118,
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  child: KeyedSubtree(
                                    key: ValueKey(tab),
                                    child: switch (tab) {
                                      0 => _home(ref),
                                      1 => const ServicesHub(),
                                      2 => ActivityTimeline(
                                        emails: emails,
                                        weatherLocation:
                                            weather.asData?.value.location,
                                      ),
                                      _ => ProfileView(
                                        email: gmail.asData?.value?.email,
                                      ),
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : _BottomNavigation(
              selected: tab,
              onSelect: ref.read(navigationProvider.notifier).select,
            ),
    );
  }

  Widget _home(WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) {
      final w = constraints.maxWidth;
      if (w >= 760) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Column(
                children: [
                  _entrance(0, const WeatherCard()),
                  const SizedBox(height: 16),
                  _entrance(2, const MusicCard()),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 5,
              child: _entrance(
                1,
                Column(
                  children: [
                    InboxCard(
                      onViewAll: () =>
                          ref.read(navigationProvider.notifier).select(2),
                    ),
                    const SizedBox(height: 16),
                    const TransportCard(),
                  ],
                ),
              ),
            ),
          ],
        );
      }
      final narrow = w < 310;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _entrance(0, const WeatherCard()),
          const SizedBox(height: 14),
          _entrance(
            1,
            narrow
                ? Column(
                    children: [
                      InboxCard(
                        onViewAll: () =>
                            ref.read(navigationProvider.notifier).select(2),
                      ),
                      const SizedBox(height: 12),
                      const TransportCard(),
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: InboxCard(
                            onViewAll: () =>
                                ref.read(navigationProvider.notifier).select(2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(child: TransportCard()),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          _entrance(2, const MusicCard()),
        ],
      );
    },
  );
  Widget _entrance(int order, Widget child) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 380 + order * 100),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - value)),
        child: child,
      ),
    ),
    child: child,
  );
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final compact = MediaQuery.sizeOf(context).width < 360;
    const icons = [
      Icons.home_rounded,
      Icons.grid_view_rounded,
      Icons.bolt_rounded,
      Icons.person_rounded,
    ];
    const labels = ['Home', 'Services', 'Activity', 'Profile'];
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: Container(
          margin: EdgeInsets.fromLTRB(
            compact ? 10 : 18,
            0,
            compact ? 10 : 18,
            10,
          ),
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? .35 : .10),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 6 : 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF161B24).withValues(alpha: .82)
                      : Colors.white.withValues(alpha: .86),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: dark
                        ? Colors.white.withValues(alpha: .10)
                        : Theme.of(context).dividerColor,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 4; i++)
                      Semantics(
                        button: true,
                        selected: selected == i,
                        label: labels[i],
                        child: InkWell(
                          onTap: () => onSelect(i),
                          borderRadius: BorderRadius.circular(22),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            height: 46,
                            padding: EdgeInsets.symmetric(
                              horizontal: selected == i
                                  ? (compact ? 12 : 18)
                                  : (compact ? 10 : 16),
                            ),
                            decoration: BoxDecoration(
                              gradient: selected == i
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFF8DB3FF),
                                        Color(0xFF6B97F8),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : null,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: selected == i
                                  ? [
                                      BoxShadow(
                                        color: AppColors.blue.withValues(
                                          alpha: .35,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  icons[i],
                                  size: 20,
                                  color: selected == i
                                      ? const Color(0xFF0A1426)
                                      : AppColors.muted,
                                ),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: selected == i
                                      ? Padding(
                                          padding: const EdgeInsets.only(
                                            left: 7,
                                          ),
                                          child: Text(
                                            labels[i],
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF0A1426),
                                            ),
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    const items = [
      (Icons.home_rounded, 'Home'),
      (Icons.grid_view_rounded, 'Services'),
      (Icons.bolt_rounded, 'Activity'),
      (Icons.person_rounded, 'Profile'),
    ];
    return SafeArea(
      right: false,
      child: Container(
        width: 86,
        margin: const EdgeInsets.fromLTRB(16, 18, 0, 24),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: dark
              ? const Color(0xFF161B24).withValues(alpha: .82)
              : Colors.white.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: dark
                ? Colors.white.withValues(alpha: .10)
                : Theme.of(context).dividerColor,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              Semantics(
                button: true,
                selected: selected == i,
                label: items[i].$2,
                child: InkWell(
                  onTap: () => onSelect(i),
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: selected == i
                          ? const LinearGradient(
                              colors: [Color(0xFF8DB3FF), Color(0xFF6B97F8)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          items[i].$1,
                          size: 21,
                          color: selected == i
                              ? const Color(0xFF0A1426)
                              : AppColors.muted,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$2,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected == i
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: selected == i
                                ? const Color(0xFF0A1426)
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (i < items.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _GradientHairlineAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _GradientHairlineAppBar({
    required this.label,
    required this.isLight,
    required this.hasNotification,
    required this.onNotifications,
    required this.onToggleTheme,
  });

  final String label;
  final bool isLight;
  final bool hasNotification;
  final VoidCallback onNotifications;
  final VoidCallback onToggleTheme;

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    final dark = !isLight;
    return AppBar(
      toolbarHeight: 57,
      titleSpacing: 20,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => LinearGradient(
                colors: dark
                    ? const [Color(0xFF5D9BFF), Color(0xFFEAF2FF)]
                    : const [Color(0xFF2B62E8), Color(0xFF0F172A)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(bounds),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.6,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.mint.withValues(alpha: .7),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              tooltip: 'Activity',
              onPressed: onNotifications,
              icon: Icon(
                Icons.notifications_none_rounded,
                size: 22,
                color: dark
                    ? Colors.white.withValues(alpha: .85)
                    : const Color(0xFF1E293B),
              ),
            ),
            if (hasNotification)
              Positioned(
                right: 11,
                top: 12,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.coral,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: IconButton(
            tooltip: isLight ? 'Dark mode' : 'Light mode',
            onPressed: onToggleTheme,
            icon: Icon(
              isLight ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
              size: 21,
              color: dark
                  ? Colors.white.withValues(alpha: .85)
                  : const Color(0xFF1E293B),
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                dark
                    ? Colors.white.withValues(alpha: .12)
                    : Colors.black.withValues(alpha: .08),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
