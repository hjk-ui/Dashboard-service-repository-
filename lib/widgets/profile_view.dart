import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/app_colors.dart';
import '../providers/gmail_provider.dart';
import '../providers/ui_provider.dart';
import 'premium_surface.dart';

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key, this.email, this.weatherLocation});

  final String? email;
  final String? weatherLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lightMode = ref.watch(themeModeProvider) == ThemeMode.light;
    final dark = !lightMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(
          'Profile',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 20),
        PremiumSurface(
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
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
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'V',
                    style: TextStyle(
                      color: Color(0xFF0A1426),
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Vishal',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  email ?? 'Connect Gmail for your inbox',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: dark
                            ? Colors.white.withValues(alpha: .07)
                            : const Color(0xFFF1F4F8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Pro Member',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _miniBadge(
                      Icons.mail_rounded,
                      email != null ? AppColors.blue : AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    _miniBadge(Icons.wb_sunny_rounded, AppColors.mint),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        PremiumSurface(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Light appearance',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  lightMode ? 'Light Mode' : 'Dark Mode',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                secondary: const Icon(Icons.palette_outlined),
                value: lightMode,
                onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
              ),
              const Divider(height: 12),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.notifications_none_rounded),
                title: Text(
                  'Notifications',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  'All alerts enabled',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PremiumSurface(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              email != null ? Icons.logout_rounded : Icons.link_rounded,
              color: email != null ? AppColors.coral : AppColors.blue,
            ),
            title: Text(
              email != null ? 'Disconnect Gmail' : 'Connected Apps',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            subtitle: Text(
              email != null ? 'Signed in as $email' : 'Connect Gmail & Spotify',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.muted,
            ),
            onTap: () {
              if (email != null) {
                ref.read(gmailProvider.notifier).disconnect();
              } else {
                ref.read(navigationProvider.notifier).select(1);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _miniBadge(IconData icon, Color color) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .16),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, size: 13, color: color),
  );
}
