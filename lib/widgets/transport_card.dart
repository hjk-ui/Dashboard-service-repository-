import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme/app_colors.dart';
import '../providers/uber_provider.dart';
import 'premium_surface.dart';
import 'shimmer_skeleton.dart';

class TransportCard extends ConsumerWidget {
  const TransportCard({super.key});

  Future<void> _book(BuildContext context) async {
    final uri = Uri.parse('https://m.uber.com/');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Uber. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uber = ref.watch(uberProvider);
    return PremiumSurface(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      onTap: () => _book(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.local_taxi_rounded,
            color: AppColors.blue,
            size: 26,
          ),
          const SizedBox(height: 14),
          const Text(
            'Rides',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          uber.when(
            loading: () => const ShimmerSkeleton(
              child: ShimmerBox(width: 88, height: 13, borderRadius: 6),
            ),
            error: (_, _) => const Text(
              'Book with Uber',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            data: (value) => Text(
              value.etaLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
