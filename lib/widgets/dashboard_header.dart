import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    this.onSearch,
    this.onSettings,
    this.onProfile,
    this.hasNotification = false,
  });
  final VoidCallback? onSearch, onSettings, onProfile;
  final bool hasNotification;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Text(
          'dailyhub',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -.6,
            color: dark ? Colors.white : const Color(0xFF15202E),
          ),
        ),
        const Spacer(),
        _HeaderActionButton(
          tooltip: 'Search',
          icon: Icons.search_rounded,
          onTap: onSearch,
        ),
        const SizedBox(width: 8),
        _HeaderActionButton(
          tooltip: 'Settings',
          icon: Icons.tune_rounded,
          onTap: onSettings,
        ),
        const SizedBox(width: 8),
        Stack(
          children: [
            InkWell(
              onTap: onProfile,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: dark ? AppColors.raised : const Color(0xFFEFF2F6),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dark
                        ? Colors.white.withValues(alpha: .08)
                        : const Color(0xFFE1E6ED),
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'V',
                  style: TextStyle(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            if (hasNotification)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.coral,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.background,
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.tooltip,
    required this.icon,
    this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: dark ? AppColors.raised : const Color(0xFFEFF2F6),
            shape: BoxShape.circle,
            border: Border.all(
              color: dark
                  ? Colors.white.withValues(alpha: .08)
                  : const Color(0xFFE1E6ED),
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: dark
                ? Colors.white.withValues(alpha: .88)
                : const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}
