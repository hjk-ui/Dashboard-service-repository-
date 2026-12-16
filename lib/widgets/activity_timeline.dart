import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../app/theme/app_colors.dart';
import '../models/email_model.dart';
import '../providers/uber_provider.dart';
import 'premium_surface.dart';

enum _ActivityFilter { all, email, weather, rides }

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

  List<_TimelineEvent> _buildEvents(UberOverview? uber) {
    final events = <_TimelineEvent>[];
    if (widget.weatherLocation != null) {
      events.add(
        _TimelineEvent(
          category: _ActivityFilter.weather,
          dotColor: AppColors.mint,
          timeLabel: 'Now',
          title: 'Weather updated',
          subtitle: 'Current conditions for ${widget.weatherLocation}',
        ),
      );
    }
    for (final email in widget.emails.take(8)) {
      events.add(
        _TimelineEvent(
          category: _ActivityFilter.email,
          dotColor: const Color(0xFFFFC861),
          timeLabel: DateFormat.jm().format(email.time),
          title: email.subject,
          subtitle: email.sender,
        ),
      );
    }
    events.add(
      _TimelineEvent(
        category: _ActivityFilter.rides,
        dotColor: AppColors.blue,
        timeLabel: uber != null ? '2m ago' : 'Ready',
        title: uber?.recentRide.title ?? 'Uber shortcut active',
        subtitle: uber?.recentRide.subtitle ??
            'Tap Rides on Home to book a trip anytime',
      ),
    );
    if (_filter == _ActivityFilter.all) return events;
    return events.where((e) => e.category == _filter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final uber = ref.watch(uberProvider).asData?.value;
    final events = _buildEvents(uber);
    const filters = [
      (_ActivityFilter.all, 'All'),
      (_ActivityFilter.email, 'Email'),
      (_ActivityFilter.weather, 'Weather'),
      (_ActivityFilter.rides, 'Rides'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(
          'Activity · Timeline',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (value, label) in filters) ...[
                GestureDetector(
                  onTap: () => setState(() => _filter = value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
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
        const SizedBox(height: 22),
        if (events.isEmpty)
          const PremiumSurface(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No activity for this filter yet.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            ),
          )
        else
          for (var i = 0; i < events.length; i++)
            _TimelineRow(
              event: events[i],
              isLast: i == events.length - 1,
            ),
      ],
    );
  }
}

class _TimelineEvent {
  const _TimelineEvent({
    required this.category,
    required this.dotColor,
    required this.timeLabel,
    required this.title,
    required this.subtitle,
  });

  final _ActivityFilter category;
  final Color dotColor;
  final String timeLabel;
  final String title;
  final String subtitle;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.isLast});
  final _TimelineEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: event.dotColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: event.dotColor.withValues(alpha: .6),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: dark
                          ? Colors.white.withValues(alpha: .10)
                          : Theme.of(context).dividerColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.timeLabel,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  PremiumSurface(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    borderRadius: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
