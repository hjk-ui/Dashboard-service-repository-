import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../app/theme/app_colors.dart';
import '../models/email_model.dart';
import '../providers/gmail_provider.dart';
import 'premium_surface.dart';
import 'shimmer_skeleton.dart';

class InboxCard extends ConsumerWidget {
  const InboxCard({super.key, this.expanded = false, this.onViewAll});
  final bool expanded;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (expanded) return const _FullInbox();
    final state = ref.watch(gmailProvider);
    final inbox = state.asData?.value;

    final String subtitle;
    if (state.isLoading) {
      subtitle = 'Loading…';
    } else if (state.hasError) {
      subtitle = 'Tap to retry';
    } else if (inbox == null) {
      subtitle = 'Connect Gmail';
    } else {
      subtitle = '${inbox.unreadCount} unread';
    }

    return PremiumSurface(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      onTap: () {
        if (inbox == null || state.hasError) {
          ref.read(gmailProvider.notifier).connect();
        } else {
          onViewAll?.call();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.mail_rounded, color: AppColors.blue, size: 26),
          const SizedBox(height: 14),
          const Text(
            'Inbox',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          if (state.isLoading)
            const ShimmerSkeleton(
              child: ShimmerBox(width: 78, height: 13, borderRadius: 6),
            )
          else
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          if (inbox?.messages.isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Text(
              inbox!.messages.first.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

class _FullInbox extends ConsumerStatefulWidget {
  const _FullInbox();

  @override
  ConsumerState<_FullInbox> createState() => _FullInboxState();
}

class _FullInboxState extends ConsumerState<_FullInbox> {
  bool _loadingMore = false;
  bool _unreadOnly = false;
  int? _expandedIndex;
  String? _loadError;

  Future<void> _loadMore() async {
    setState(() {
      _loadingMore = true;
      _loadError = null;
    });
    try {
      await ref.read(gmailProvider.notifier).loadMore();
    } catch (error) {
      if (mounted) {
        setState(() => _loadError = '$error'.replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _loadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(gmailProvider);
    final inbox = state.asData?.value;
    final messages = inbox == null
        ? const <EmailModel>[]
        : (_unreadOnly
              ? inbox.messages.where((m) => m.isUnread).toList()
              : inbox.messages);

    return PremiumSurface(
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.hasError) ...[
            const Row(
              children: [
                Icon(Icons.mail_rounded, color: AppColors.blue),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Gmail inbox',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('${state.error}'.replaceFirst('Bad state: ', '')),
            TextButton(
              onPressed: () => ref.read(gmailProvider.notifier).connect(),
              child: const Text('Try again'),
            ),
          ] else if (inbox == null) ...[
            const Row(
              children: [
                Icon(Icons.mail_rounded, color: AppColors.blue),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Gmail inbox',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Connect your Google account to see your inbox.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => ref.read(gmailProvider.notifier).connect(),
              icon: const Icon(Icons.link_rounded),
              label: const Text('Connect Gmail'),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: dark
                    ? AppColors.blue.withValues(alpha: .12)
                    : const Color(0xFFEEF4FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: dark
                      ? AppColors.blue.withValues(alpha: .22)
                      : const Color(0xFFDCE7FE),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${inbox.unreadCount} Unread',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          TextSpan(
                            text: ' · ${inbox.email}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Unread only',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    height: 24,
                    child: Switch.adaptive(
                      value: _unreadOnly,
                      activeTrackColor: dark
                          ? AppColors.blue
                          : const Color(0xFF3E72F2),
                      onChanged: (v) => setState(() {
                        _unreadOnly = v;
                        _expandedIndex = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (messages.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    _unreadOnly
                        ? 'No unread messages.'
                        : 'Your inbox is empty.',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
              ),
            for (var i = 0; i < messages.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 22,
                  color: dark
                      ? Colors.white.withValues(alpha: .08)
                      : Theme.of(context).dividerColor,
                ),
              _InboxMessageRow(
                email: messages[i],
                expanded: _expandedIndex == i,
                onTap: () => setState(() {
                  _expandedIndex = _expandedIndex == i ? null : i;
                }),
              ),
            ],
            if (_loadError != null) ...[
              const SizedBox(height: 8),
              Text(
                _loadError!,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
            if (inbox.nextPageToken != null)
              Center(
                child: TextButton(
                  onPressed: _loadingMore ? null : _loadMore,
                  child: Text(_loadingMore ? 'Loading…' : 'Load more messages'),
                ),
              ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () =>
                      ref.read(gmailProvider.notifier).disconnect(),
                  child: const Text('Disconnect Gmail'),
                ),
                IconButton(
                  tooltip: 'Refresh Gmail',
                  onPressed: () => ref.read(gmailProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InboxMessageRow extends StatelessWidget {
  const _InboxMessageRow({
    required this.email,
    required this.expanded,
    required this.onTap,
  });

  final EmailModel email;
  final bool expanded;
  final VoidCallback onTap;

  static String _cleanSender(String raw) {
    final angle = raw.indexOf('<');
    final name = (angle > 0 ? raw.substring(0, angle) : raw).trim();
    return name.replaceAll('"', '');
  }

  static ({Color bg, Color fg}) _avatarPalette(String name, bool dark) {
    const light = [
      (bg: Color(0xFFE0E7FF), fg: Color(0xFF3730A3)),
      (bg: Color(0xFFFFEDD5), fg: Color(0xFF9A3412)),
      (bg: Color(0xFFD1FAE5), fg: Color(0xFF065F46)),
      (bg: Color(0xFFE0F2FE), fg: Color(0xFF075985)),
      (bg: Color(0xFFFCE7F3), fg: Color(0xFF9D174D)),
    ];
    const darkList = [
      (bg: Color(0xFF312E81), fg: Color(0xFFC7D2FE)),
      (bg: Color(0xFF7C2D12), fg: Color(0xFFFED7AA)),
      (bg: Color(0xFF064E3B), fg: Color(0xFFA7F3D0)),
      (bg: Color(0xFF0C4A6E), fg: Color(0xFFBAE6FD)),
      (bg: Color(0xFF831843), fg: Color(0xFFFBCFE8)),
    ];
    final palettes = dark ? darkList : light;
    return palettes[name.hashCode.abs() % palettes.length];
  }

  static ({String label, Color bg, Color fg}) _categoryTag(
    EmailModel email,
    bool dark,
  ) {
    final text = '${email.sender} ${email.subject} ${email.preview}'
        .toLowerCase();
    if (text.contains('security') ||
        text.contains('oauth') ||
        text.contains('login') ||
        text.contains('verify') ||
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
        text.contains('payment') ||
        text.contains('order') ||
        text.contains('stripe') ||
        text.contains('uber')) {
      return (
        label: 'Receipt',
        bg: dark
            ? AppColors.mint.withValues(alpha: .18)
            : const Color(0xFFD1FAE5),
        fg: dark ? AppColors.mint : const Color(0xFF047857),
      );
    }
    if (text.contains('design') ||
        text.contains('figma') ||
        text.contains('review')) {
      return (
        label: 'Design',
        bg: dark
            ? AppColors.blue.withValues(alpha: .18)
            : const Color(0xFFEDE9FE),
        fg: dark ? AppColors.blue : const Color(0xFF5B21B6),
      );
    }
    return (
      label: 'Update',
      bg: dark
          ? AppColors.blue.withValues(alpha: .18)
          : const Color(0xFFE0ECFF),
      fg: dark ? AppColors.blue : const Color(0xFF1E40AF),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final sender = _cleanSender(email.sender);
    final initial = sender.isNotEmpty ? sender[0].toUpperCase() : '?';
    final palette = _avatarPalette(sender, dark);
    final tag = _categoryTag(email, dark);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.bg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: palette.fg,
                  ),
                ),
              ),
              if (email.isUnread)
                Positioned(
                  bottom: 0,
                  right: -1,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF7FA8FF),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: dark ? AppColors.surface : Colors.white,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sender,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: email.isUnread
                              ? FontWeight.w800
                              : FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat.jm().format(email.time),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  email.subject,
                  maxLines: expanded ? 3 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        email.preview,
                        maxLines: expanded ? 5 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: tag.fg,
                        ),
                      ),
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
}
