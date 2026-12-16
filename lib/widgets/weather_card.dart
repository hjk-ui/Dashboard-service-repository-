import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/dashboard_provider.dart';
import 'shimmer_skeleton.dart';

class WeatherCard extends ConsumerWidget {
  const WeatherCard({super.key});

  IconData _icon(int code) => code <= 1
      ? Icons.wb_sunny_rounded
      : code <= 3
      ? Icons.wb_cloudy_rounded
      : code <= 48
      ? Icons.cloud_rounded
      : code <= 67
      ? Icons.water_drop_rounded
      : Icons.thunderstorm_rounded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    const ink = Colors.white;
    final subInk = Colors.white.withValues(alpha: .82);
    final data = weather.asData?.value;
    final rainy = data != null && data.code >= 51;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: rainy
                ? const [Color(0xFF435F87), Color(0xFF2C4160)]
                : const [
                    Color(0xFF3E72F2),
                    Color(0xFF6885F6),
                    Color(0xFF848FFA),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: .18)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4371F2).withValues(alpha: .30),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: IgnorePointer(
                child: Icon(
                  _icon(data?.code ?? 0),
                  size: 140,
                  color: Colors.white.withValues(alpha: .12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Weather',
                          style: TextStyle(
                            color: ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  weather.when(
                    loading: () => ShimmerSkeleton(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: const [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShimmerBox(
                                  width: 104,
                                  height: 50,
                                  borderRadius: 14,
                                ),
                                SizedBox(height: 10),
                                ShimmerBox(
                                  width: 130,
                                  height: 16,
                                  borderRadius: 8,
                                ),
                                SizedBox(height: 6),
                                ShimmerBox(
                                  width: 92,
                                  height: 12,
                                  borderRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          ShimmerBox(width: 64, height: 64, borderRadius: 32),
                        ],
                      ),
                    ),
                    error: (error, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          error.toString().replaceFirst('Bad state: ', ''),
                          style: const TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: ink),
                          onPressed: () => ref.invalidate(weatherProvider),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                    data: (value) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final compact = constraints.maxWidth < 290;
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${value.temperature.round()}°',
                                        style: TextStyle(
                                          color: ink,
                                          fontSize: compact ? 42 : 52,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -2.2,
                                          height: 1.05,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        value.location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: ink,
                                          fontSize: compact ? 15 : 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        value.description,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: subInk,
                                          fontSize: compact ? 12 : 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: .86, end: 1),
                                  duration: const Duration(milliseconds: 900),
                                  curve: Curves.easeOutBack,
                                  builder: (context, scale, child) =>
                                      Transform.scale(
                                        scale: scale,
                                        child: child,
                                      ),
                                  child: Icon(
                                    _icon(value.code),
                                    color: Colors.white.withValues(alpha: .94),
                                    size: compact ? 50 : 64,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        Text(
                          value.updatedAt == null
                              ? 'Live weather · Open-Meteo'
                              : 'Updated ${DateFormat.jm().format(value.updatedAt!)} · Open-Meteo',
                          style: TextStyle(color: subInk, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
