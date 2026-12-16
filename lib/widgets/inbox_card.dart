import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../app/theme/app_colors.dart';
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
    final state = ref.watch(gmailProvider);
    final inbox = state.asData?.value;
    return PremiumSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mail_rounded, color: AppColors.blue),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Gmail inbox',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              if (inbox != null)
                IconButton(
                  tooltip: 'Refresh Gmail',
                  onPressed: () => ref.read(gmailProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (state.hasError) ...[
            Text('${state.error}'.replaceFirst('Bad state: ', '')),
            TextButton(
              onPressed: () => ref.read(gmailProvider.notifier).connect(),
              child: const Text('Try again'),
            ),
          ] else if (inbox == null) ...[
            const Text('Connect your Google account to see your inbox.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => ref.read(gmailProvider.notifier).connect(),
              icon: const Icon(Icons.link_rounded),
              label: const Text('Connect Gmail'),
            ),
          ] else ...[
            Text(
              inbox.email,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              '${inbox.unreadCount} unread · ${inbox.messages.length} shown',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (inbox.messages.isEmpty)
              const Text(
                'Your inbox is empty.',
                style: TextStyle(color: AppColors.muted),
              ),
            for (final email in inbox.messages) ...[
              const Divider(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 8),
                    child: Icon(
                      Icons.circle,
                      size: 7,
                      color: email.isUnread
                          ? AppColors.blue
                          : AppColors.muted.withValues(alpha: .25),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          email.sender,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: email.isUnread
                                ? FontWeight.w800
                                : FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          email.subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          email.preview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat.MMMd().format(email.time),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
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
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => ref.read(gmailProvider.notifier).disconnect(),
              child: const Text('Disconnect Gmail'),
            ),
          ],
        ],
      ),
    );
  }
}
