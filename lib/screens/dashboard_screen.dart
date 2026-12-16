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
    final dark = Theme.of(context).brightness == Brightness.dark;
    const sectionNames = ['Home', 'Services', 'Activity', 'Profile'];
    return Scaffold(
      extendBody: true,
      appBar: _EditorialCurvedAppBar(
        subtitlePill: tab == 0 ? 'dailyhub' : 'dailyhub · ${sectionNames[tab]}',
        location: weather.asData?.value.location,
        onRefresh: () => _refresh(ref),
        onProfile: () => ref.read(navigationProvider.notifier).select(3),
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
          SafeArea(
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
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            compact ? 18 : 28,
                            18,
                            compact ? 18 : 28,
                            118,
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            child: KeyedSubtree(
                              key: ValueKey(tab),
                              child: switch (tab) {
                                0 => _home(ref),
                                1 => ServicesHub(
                                  onSyncAll: () => _refresh(ref),
                                ),
                                2 => ActivityTimeline(
                                  emails: emails,
                                  weatherLocation:
                                      weather.asData?.value.location,
                                ),
                                _ => ProfileView(
                                  email: gmail.asData?.value?.email,
                                  weatherLocation:
                                      weather.asData?.value.location,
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
        ],
      ),
      bottomNavigationBar: _BottomNavigation(
        selected: tab,
        onSelect: ref.read(navigationProvider.notifier).select,
      ),
    );
  }

  Widget _home(WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _entrance(0, const WeatherCard()),
      const SizedBox(height: 14),
      _entrance(
        1,
        IntrinsicHeight(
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
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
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
                              horizontal: selected == i ? 18 : 16,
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

class _EditorialCurvedAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _EditorialCurvedAppBar({
    required this.subtitlePill,
    required this.onRefresh,
    required this.onProfile,
    this.location,
  });

  final String subtitlePill;
  final String? location;
  final VoidCallback onRefresh;
  final VoidCallback onProfile;

  @override
  Size get preferredSize => const Size.fromHeight(92);

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning, Vishal';
    if (hour < 17) return 'Good afternoon, Vishal';
    return 'Good evening, Vishal';
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      painter: _CurvedHeaderPainter(dark: dark),
      child: AppBar(
        toolbarHeight: 84,
        titleSpacing: 18,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _greeting(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -.4,
                color: dark ? Colors.white : const Color(0xFF15202E),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: dark
                    ? Colors.white.withValues(alpha: .08)
                    : Colors.black.withValues(alpha: .06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: dark
                      ? Colors.white.withValues(alpha: .10)
                      : Colors.black.withValues(alpha: .06),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.mint,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    subtitlePill,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: dark
                          ? Colors.white.withValues(alpha: .86)
                          : const Color(0xFF334155),
                    ),
                  ),
                  if (location != null) ...[
                    Text(
                      ' · $location',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        actions: [
          Tooltip(
            message: 'Sync all',
            child: InkWell(
              onTap: onRefresh,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: .08)
                      : const Color(0xFFEFF2F6),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dark
                        ? Colors.white.withValues(alpha: .12)
                        : const Color(0xFFE1E6ED),
                  ),
                ),
                child: Icon(
                  Icons.sync_rounded,
                  size: 19,
                  color: dark ? Colors.white : const Color(0xFF1E293B),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: InkWell(
              onTap: onProfile,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF9EE1C1), Color(0xFF6B97F8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.blue.withValues(alpha: .32),
                      blurRadius: 10,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text(
                  'V',
                  style: TextStyle(
                    color: Color(0xFF0A1426),
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurvedHeaderPainter extends CustomPainter {
  const _CurvedHeaderPainter({required this.dark});
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final curvePath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - 14)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height + 6,
        0,
        size.height - 14,
      )
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dark
            ? const [Color(0xFF121A26), Color(0xFF0D131D)]
            : const [Color(0xFFFFFFFF), Color(0xFFF3F6FA)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(curvePath, fillPaint);

    final edgePath = Path()
      ..moveTo(0, size.height - 14)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height + 6,
        size.width,
        size.height - 14,
      );

    final glowPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          (dark ? const Color(0xFF56B9FF) : AppColors.blue)
              .withValues(alpha: dark ? .55 : .35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, size.height - 18, size.width, 24))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(edgePath, glowPaint);

    final crispPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          (dark ? const Color(0xFF8CD3FF) : AppColors.blue)
              .withValues(alpha: dark ? .75 : .45),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, size.height - 18, size.width, 24))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawPath(edgePath, crispPaint);
  }

  @override
  bool shouldRepaint(covariant _CurvedHeaderPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
