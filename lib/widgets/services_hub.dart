import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/app_colors.dart';
import '../providers/dashboard_provider.dart';
import '../providers/gmail_provider.dart';
import '../providers/spotify_provider.dart';
import '../providers/uber_provider.dart';
import 'inbox_card.dart';
import 'music_card.dart';
import 'premium_surface.dart';
import 'uber_service_view.dart';
import 'weather_card.dart';

class ServicesHub extends ConsumerStatefulWidget {
  const ServicesHub({super.key});

  @override
  ConsumerState<ServicesHub> createState() => _ServicesHubState();
}

class _ServicesHubState extends ConsumerState<ServicesHub> {
  int _selected = 0;

  static const _labels = ['Weather', 'Gmail', 'Uber', 'Spotify'];
  static const _icons = [
    Icons.wb_sunny_rounded,
    Icons.mail_rounded,
    Icons.local_taxi_rounded,
    Icons.graphic_eq_rounded,
  ];

  Future<void> _refreshSelected() async {
    switch (_selected) {
      case 0:
        ref.invalidate(weatherProvider);
        try {
          await ref.read(weatherProvider.future);
        } catch (_) {
          // The weather card displays the error and its retry action.
        }
      case 1:
        await ref.read(gmailProvider.notifier).refresh();
      case 2:
        ref.invalidate(uberProvider);
        try {
          await ref.read(uberProvider.future);
        } catch (_) {}
      case 3:
        await ref.read(spotifyProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final weather = ref.watch(weatherProvider);
    final gmail = ref.watch(gmailProvider);
    final spotify = ref.watch(spotifyProvider);
    final uber = ref.watch(uberProvider);
    final statuses = [
      weather.isLoading
          ? 'Updating'
          : weather.hasError
          ? 'Needs attention'
          : 'Live',
      gmail.isLoading
          ? 'Connecting'
          : gmail.hasError
          ? 'Needs attention'
          : gmail.asData?.value == null
          ? 'Connect account'
          : 'Connected',
      uber.isLoading
          ? 'Updating'
          : uber.asData?.value != null
          ? '${uber.asData!.value.etaMinutes}m ETA'
          : 'Opens Uber',
      spotify.isLoading
          ? 'Connecting'
          : spotify.hasError
          ? 'Needs attention'
          : spotify.asData?.value.connected == true
          ? 'Connected'
          : 'Connect account',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(
          'Your services',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text(
          'Choose a service to see live information and actions.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final columns = w >= 680 ? 4 : 2;
            final ratio = w < 340
                ? 1.45
                : w >= 600
                ? 1.55
                : 1.75;
            return GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: ratio,
              ),
              itemCount: _labels.length,
              itemBuilder: (context, index) {
                final selected = _selected == index;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: '${_labels[index]} service',
                  child: PremiumSurface(
                    padding: const EdgeInsets.all(12),
                    borderRadius: 20,
                    onTap: () => setState(() => _selected = index),
                    color: selected
                        ? AppColors.blue.withValues(alpha: .16)
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _icons[index],
                              color: selected
                                  ? AppColors.blue
                                  : AppColors.muted,
                              size: 21,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                _labels[index],
                                maxLines: 1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          statuses[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: selected ? AppColors.blue : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                _labels[_selected],
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Refresh ${_labels[_selected]}',
              onPressed: _refreshSelected,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_selected),
            child: switch (_selected) {
              0 => const WeatherCard(),
              1 => const InboxCard(expanded: true),
              2 => const UberServiceView(),
              _ => const MusicCard(),
            },
          ),
        ),
      ],
    );
  }
}
