import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../app/theme/app_colors.dart';
import '../models/email_model.dart';
import '../providers/gmail_provider.dart';
import '../providers/spotify_provider.dart';
import 'premium_surface.dart';

enum _ActivityFilter { all, email, weather, rides, music }

class ActivityTimeline extends ConsumerStatefulWidget {
  const ActivityTimeline({
    super.key,
    required this.emails,
    this.weatherLocation,
  });

  final List<EmailModel> emails;
  final String? weatherLocation;

  @override
  ConsumerState<ActivityTimeline> createState() => _ActivityTimelineState();
}

class _ActivityTimelineState extends ConsumerState<ActivityTimeline> {
  _ActivityFilter _filter = _ActivityFilter.all;
  String? _selectedSender;
  int? _expandedEmailIndex;

  List<_VipSender> _buildVipSenders() {
    final map = <String, _VipSender>{};
    for (final email in widget.emails) {
      final name = _SmartEmailBubble.cleanSender(email.sender);
      if (name.isEmpty) continue;
      final existing = map[name];
      if (existing == null) {
        map[name] = _VipSender(
          name: name,
          shortName: name.split(' ').first,
          unreadCount: email.isUnread ? 1 : 0,
          latest: email.time,
        );
      } else {
        map[name] = _VipSender(
          name: name,
          shortName: existing.shortName,
          unreadCount: existing.unreadCount + (email.isUnread ? 1 : 0),
          latest: email.time.isAfter(existing.latest)
              ? email.time
              : existing.latest,
        );
      }
    }
    final list = map.values.toList()
      ..sort((a, b) {
        final unreadCmp = b.unreadCount.compareTo(a.unreadCount);
        return unreadCmp != 0 ? unreadCmp : b.latest.compareTo(a.latest);
      });
    return list.take(8).toList();
  }

  List<_TimelineEvent> _buildOtherEvents(SpotifyTrack? track) {
    final events = <_TimelineEvent>[];
    if ((_filter == _ActivityFilter.all ||
            _filter == _ActivityFilter.weather) &&
        widget.weatherLocation != null) {
      events.add(
        _TimelineEvent(
          icon: Icons.wb_sunny_rounded,
          iconBg: const Color(0xFF10B981),
          serviceName: 'Weather',
          tagLabel: 'Live',
          tagBgLight: const Color(0xFFD1FAE5),
          tagFgLight: const Color(0xFF047857),
          tagBgDark: AppColors.mint.withValues(alpha: .18),
          tagFgDark: AppColors.mint,
          timeLabel: 'Now',
          title: 'Current conditions in ${widget.weatherLocation}',
          subtitle:
              'Live forecast synced with your location for ${widget.weatherLocation}.',
        ),
      );
    }
    if (_filter == _ActivityFilter.all || _filter == _ActivityFilter.rides) {
      events.add(
        _TimelineEvent(
          icon: Icons.local_taxi_rounded,
          iconBg: const Color(0xFF3E72F2),
          serviceName: 'Uber',
          tagLabel: 'Rides',
          tagBgLight: const Color(0xFFE0E7FF),
          tagFgLight: const Color(0xFF3730A3),
          tagBgDark: AppColors.blue.withValues(alpha: .18),
          tagFgDark: AppColors.blue,
          timeLabel: 'Ready',
          title: 'Book a ride with Uber',
          subtitle: 'Opens Uber to choose a destination and confirm a booking.',
        ),
      );
    }
    if (track != null &&
        (_filter == _ActivityFilter.all || _filter == _ActivityFilter.music)) {
      events.add(
        _TimelineEvent(
          icon: Icons.music_note_rounded,
          iconBg: AppColors.mint,
          serviceName: 'Spotify',
          tagLabel: track.isPlaying ? 'Playing' : 'Paused',
          tagBgLight: const Color(0xFFD1FAE5),
          tagFgLight: const Color(0xFF047857),
          tagBgDark: AppColors.mint.withValues(alpha: .18),
          tagFgDark: AppColors.mint,
          timeLabel: 'Now',
          title: track.title,
          subtitle: track.artist,
        ),
      );
    }
    return events;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final vipSenders = _buildVipSenders();
    final track = ref.watch(spotifyProvider).asData?.value.track;

    final showEmails =
        _filter == _ActivityFilter.all || _filter == _ActivityFilter.email;
    var emails = showEmails
        ? widget.emails.take(15).toList()
        : const <EmailModel>[];
    if (_selectedSender != null) {
      emails = emails
          .where(
            (e) => _SmartEmailBubble.cleanSender(e.sender) == _selectedSender,
          )
          .toList();
    }

    final otherEvents = _selectedSender == null
        ? _buildOtherEvents(track)
        : const <_TimelineEvent>[];
    final isEmpty = emails.isEmpty && otherEvents.isEmpty;

    const filters = [
      (_ActivityFilter.all, 'All'),
      (_ActivityFilter.email, 'Email'),
      (_ActivityFilter.weather, 'Weather'),
      (_ActivityFilter.rides, 'Rides'),
      (_ActivityFilter.music, 'Music'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        if (vipSenders.isNotEmpty) ...[
          Row(
            children: [
              const Expanded(
                child: Text(
                  'VIP Senders',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              if (_selectedSender != null)
                GestureDetector(
                  onTap: () => setState(() {
                    _selectedSender = null;
                    _expandedEmailIndex = null;
                  }),
                  child: Text(
                    'Show all',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: dark ? AppColors.blue : const Color(0xFF3E72F2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: vipSenders.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final sender = vipSenders[index];
                final selected = _selectedSender == sender.name;
                return _VipAvatarItem(
                  sender: sender,
                  selected: selected,
                  onTap: () => setState(() {
                    _selectedSender = selected ? null : sender.name;
                    _expandedEmailIndex = null;
                    if (_selectedSender != null) {
                      _filter = _ActivityFilter.all;
                    }
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],
        const Text(
          'Smart Bubbles & Sender Clusters',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (value, label) in filters) ...[
                GestureDetector(
                  onTap: () => setState(() {
                    _filter = value;
                    _selectedSender = null;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _filter == value
                          ? AppColors.blue
                          : (dark ? AppColors.surface : Colors.white),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _filter == value
                            ? AppColors.blue
                            : (dark
                                  ? Colors.white.withValues(alpha: .08)
                                  : Theme.of(context).dividerColor),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _filter == value
                            ? const Color(0xFF0A1426)
                            : AppColors.muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (isEmpty)
          const PremiumSurface(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No activity for this filter yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            ),
          )
        else ...[
          if (showEmails && widget.emails.isEmpty) ...[
            PremiumSurface(
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.blue.withValues(alpha: .16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.mail_rounded,
                      color: dark ? AppColors.blue : const Color(0xFF3E72F2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Connect Gmail for Smart Bubbles',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Sign in to see VIP Senders & message clusters here.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => ref.read(gmailProvider.notifier).connect(),
                    child: const Text('Connect'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < emails.length; i++) ...[
            _StaggeredBubbleRow(
              alignRight: i.isOdd,
              showUnreadDot: emails[i].isUnread,
              child: _SmartEmailBubble(
                email: emails[i],
                alignRight: i.isOdd,
                expanded: _expandedEmailIndex == i,
                onTap: () => setState(() {
                  _expandedEmailIndex = _expandedEmailIndex == i ? null : i;
                }),
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < otherEvents.length; i++) ...[
            _StaggeredBubbleRow(
              alignRight: (emails.length + i).isOdd,
              showUnreadDot: false,
              child: _SmartServiceBubble(
                event: otherEvents[i],
                alignRight: (emails.length + i).isOdd,
              ),
            ),
            if (i < otherEvents.length - 1) const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}

class _VipSender {
  const _VipSender({
    required this.name,
    required this.shortName,
    required this.unreadCount,
    required this.latest,
  });

  final String name;
  final String shortName;
  final int unreadCount;
  final DateTime latest;
}

class _VipAvatarItem extends StatelessWidget {
  const _VipAvatarItem({
    required this.sender,
    required this.selected,
    required this.onTap,
  });

  final _VipSender sender;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = _SmartEmailBubble.avatarColors(sender.name, dark);
    final initial = sender.shortName.isNotEmpty
        ? sender.shortName[0].toUpperCase()
        : '?';
    final hasRing = selected || sender.unreadCount > 0;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 62,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF3E72F2)
                          : hasRing
                          ? const Color(0xFF91B6FF)
                          : (dark
                                ? Colors.white.withValues(alpha: .12)
                                : Colors.black.withValues(alpha: .08)),
                      width: selected ? 2.5 : 2,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.bg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: palette.fg,
                      ),
                    ),
                  ),
                ),
                if (sender.unreadCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7FA8FF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: dark
                              ? AppColors.background
                              : const Color(0xFFF4F6FA),
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${sender.unreadCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              sender.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected
                    ? (dark ? AppColors.blue : const Color(0xFF3E72F2))
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaggeredBubbleRow extends StatelessWidget {
  const _StaggeredBubbleRow({
    required this.alignRight,
    required this.showUnreadDot,
    required this.child,
  });

  final bool alignRight;
  final bool showUnreadDot;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: alignRight ? 38 : 0,
        right: alignRight ? 0 : 32,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 16,
            child: showUnreadDot
                ? Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF81A9FF),
                        shape: BoxShape.circle,
                      ),
                    ),
                  )
                : null,
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _SmartEmailBubble extends StatelessWidget {
  const _SmartEmailBubble({
    required this.email,
    required this.alignRight,
    required this.expanded,
    required this.onTap,
  });

  final EmailModel email;
  final bool alignRight;
  final bool expanded;
  final VoidCallback onTap;

  static String cleanSender(String raw) {
    final angle = raw.indexOf('<');
    final name = (angle > 0 ? raw.substring(0, angle) : raw).trim();
    return name.replaceAll('"', '');
  }

  static ({Color bg, Color fg}) avatarColors(String name, bool dark) {
    const lightPalettes = [
      (bg: Color(0xFF1F2937), fg: Colors.white),
      (bg: Color(0xFF5B5CE6), fg: Colors.white),
      (bg: Color(0xFF0EA5E9), fg: Colors.white),
      (bg: Color(0xFF10B981), fg: Colors.white),
      (bg: Color(0xFFF59E0B), fg: Colors.white),
      (bg: Color(0xFFEC4899), fg: Colors.white),
    ];
    const darkPalettes = [
      (bg: Color(0xFF334155), fg: Colors.white),
      (bg: Color(0xFF4F46E5), fg: Colors.white),
      (bg: Color(0xFF0284C7), fg: Colors.white),
      (bg: Color(0xFF059669), fg: Colors.white),
      (bg: Color(0xFFD97706), fg: Colors.white),
      (bg: Color(0xFFDB2777), fg: Colors.white),
    ];
    final list = dark ? darkPalettes : lightPalettes;
    return list[name.hashCode.abs() % list.length];
  }

  static String _formatRelativeTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(time.year, time.month, time.day);
    final diff = today.difference(date).inDays;
    if (diff == 0) return DateFormat.jm().format(time);
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    return DateFormat.MMMd().format(time);
  }

  static ({String label, Color bg, Color fg}) _categoryTag(
    EmailModel email,
    bool dark,
  ) {
    final text = '${email.sender} ${email.subject} ${email.preview}'
        .toLowerCase();
    if (text.contains('security') ||
        text.contains('oauth') ||
        text.contains('verify') ||
        text.contains('otp') ||
        text.contains('password') ||
        text.contains('login') ||
        text.contains('alert')) {
      return (
        label: 'Security',
        bg: dark
            ? const Color(0xFFEF4444).withValues(alpha: .20)
            : const Color(0xFFFEE2E2),
        fg: dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C),
      );
    }
    if (text.contains('receipt') ||
        text.contains('invoice') ||
        text.contains('order') ||
        text.contains('trip') ||
        text.contains('payment') ||
        text.contains('uber') ||
        text.contains('stripe')) {
      return (
        label: 'Receipt',
        bg: dark
            ? AppColors.mint.withValues(alpha: .18)
            : const Color(0xFFD1FAE5),
        fg: dark ? AppColors.mint : const Color(0xFF047857),
      );
    }
    if (text.contains('aws') ||
        text.contains('cloud') ||
        text.contains('billing')) {
      return (
        label: 'Cloud',
        bg: dark
            ? Colors.white.withValues(alpha: .10)
            : const Color(0xFFF1F5F9),
        fg: dark ? AppColors.muted : const Color(0xFF475569),
      );
    }
    return (
      label: 'Update',
      bg: dark
          ? AppColors.blue.withValues(alpha: .18)
          : const Color(0xFFE0E7FF),
      fg: dark ? AppColors.blue : const Color(0xFF3730A3),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tag = _categoryTag(email, dark);
    final sender = cleanSender(email.sender);
    final palette = avatarColors(sender, dark);
    final initial = sender.isNotEmpty ? sender[0].toUpperCase() : '?';
    final time = _formatRelativeTime(email.time);

    final borderColor = email.isUnread
        ? (dark
              ? AppColors.blue.withValues(alpha: .65)
              : const Color(0xFF91B6FF))
        : (dark
              ? Colors.white.withValues(alpha: .08)
              : Theme.of(context).dividerColor);

    final bgColor = dark ? AppColors.surface : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(alignRight ? 20 : 6),
            topRight: Radius.circular(alignRight ? 6 : 20),
            bottomLeft: const Radius.circular(20),
            bottomRight: const Radius.circular(20),
          ),
          border: Border.all(
            color: borderColor,
            width: email.isUnread ? 1.4 : 1,
          ),
          boxShadow: dark
              ? null
              : [
                  if (email.isUnread)
                    BoxShadow(
                      color: const Color(0xFF91B6FF).withValues(alpha: .28),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    )
                  else
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: palette.bg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: palette.fg,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    sender,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  time,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: tag.bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: tag.fg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              email.subject,
              maxLines: expanded ? 3 : 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (email.preview.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                email.preview,
                maxLines: expanded ? 6 : 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineEvent {
  const _TimelineEvent({
    required this.icon,
    required this.iconBg,
    required this.serviceName,
    required this.tagLabel,
    required this.tagBgLight,
    required this.tagFgLight,
    required this.tagBgDark,
    required this.tagFgDark,
    required this.timeLabel,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final String serviceName;
  final String tagLabel;
  final Color tagBgLight;
  final Color tagFgLight;
  final Color tagBgDark;
  final Color tagFgDark;
  final String timeLabel;
  final String title;
  final String subtitle;
}

class _SmartServiceBubble extends StatelessWidget {
  const _SmartServiceBubble({required this.event, required this.alignRight});

  final _TimelineEvent event;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: dark ? AppColors.surface : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(alignRight ? 20 : 6),
          topRight: Radius.circular(alignRight ? 6 : 20),
          bottomLeft: const Radius.circular(20),
          bottomRight: const Radius.circular(20),
        ),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: .08)
              : Theme.of(context).dividerColor,
        ),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: event.iconBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(event.icon, size: 13, color: Colors.white),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  event.serviceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                event.timeLabel,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: dark ? event.tagBgDark : event.tagBgLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  event.tagLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: dark ? event.tagFgDark : event.tagFgLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            event.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            event.subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
