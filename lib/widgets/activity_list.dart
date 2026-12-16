import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app/theme/app_colors.dart';
import '../models/email_model.dart';
import 'premium_surface.dart';

class ActivityList extends StatelessWidget {
  const ActivityList({super.key, required this.emails, this.weatherLocation});
  final List<EmailModel> emails;
  final String? weatherLocation;
  @override
  Widget build(BuildContext context) {
    final items = emails.take(4).toList();
    return PremiumSurface(
      child: Column(
        children: [
          if (weatherLocation != null)
            _row(
              Icons.wb_cloudy_outlined,
              AppColors.blue,
              'Weather updated',
              'Current conditions for $weatherLocation',
              'Now',
              true,
              items.isNotEmpty,
            ),
          for (var i = 0; i < items.length; i++)
            _row(
              Icons.mail_outline_rounded,
              const Color(0xFFEA6B66),
              items[i].subject,
              items[i].sender,
              DateFormat.jm().format(items[i].time),
              items[i].isUnread,
              i < items.length - 1,
            ),
          if (items.isEmpty && weatherLocation == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, color: AppColors.muted),
                  SizedBox(height: 8),
                  Text(
                    'Your activity will appear here',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(
    IconData icon,
    Color color,
    String title,
    String subtitle,
    String time,
    bool important,
    bool connector,
  ) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          if (connector)
            Container(width: 1, height: 33, color: AppColors.border),
        ],
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: important ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 6),
      Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          time,
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ),
    ],
  );
}
