import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:url_launcher/url_launcher.dart';

import '../app/theme/app_colors.dart';
import '../models/ride_model.dart';
import '../providers/uber_provider.dart';
import 'premium_surface.dart';
import 'shimmer_skeleton.dart';

class UberServiceView extends ConsumerWidget {
  const UberServiceView({super.key});

  Future<void> _openUber(BuildContext context) async {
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
    final driverAsync = ref.watch(uberDriverLocationProvider);
    final pickup =
        ref.watch(uberPickupLocationProvider).asData?.value ??
        const LatLng(30.7333, 76.7794);
    final waypoint = driverAsync.asData?.value;

    return uber.when(
      loading: () => const _UberLoadingSkeleton(),
      error: (_, _) => PremiumSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Could not load the ride preview',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => ref.invalidate(uberProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (data) {
        final eta = waypoint?.etaMinutes ?? data.etaMinutes;
        final location = waypoint?.location ?? 'Sector 17 Plaza';
        final distance = waypoint?.distance ?? '1.2 km away';
        final driverPosition =
            waypoint?.position ??
            LatLng(pickup.latitude + 0.0058, pickup.longitude - 0.0064);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'DEMO RIDE · Sample driver, ETA, route, and history. Your real rides are available in Uber.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            PremiumSurface(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.mint.withValues(alpha: .7),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Sample ride · Driver on the way',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mint.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$eta min',
                          style: const TextStyle(
                            color: AppColors.mint,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _LiveDriverMap(
                    pickup: pickup,
                    driverPosition: driverPosition,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.my_location_rounded,
                        size: 16,
                        color: AppColors.blue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        distance,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.blue.withValues(alpha: .16),
                        child: Text(
                          data.driverName[0],
                          style: const TextStyle(
                            color: AppColors.blue,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${data.driverName} · ${data.driverRating} ★',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              data.vehicleInfo,
                              maxLines: 1,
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
                      FilledButton(
                        onPressed: () => _openUber(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.mint,
                          foregroundColor: const Color(0xFF0E291C),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 36),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: const Text(
                          'Open Uber',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Sample ride history',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            PremiumSurface(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  for (var i = 0; i < data.previousRides.length; i++) ...[
                    _PreviousRideRow(ride: data.previousRides[i]),
                    if (i < data.previousRides.length - 1)
                      const Divider(height: 8),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LiveDriverMap extends StatelessWidget {
  const _LiveDriverMap({required this.pickup, required this.driverPosition});

  final LatLng pickup;
  final LatLng driverPosition;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final routePoints = uberRoutePoints(pickup);
    final center = LatLng(
      (pickup.latitude + driverPosition.latitude) / 2,
      (pickup.longitude + driverPosition.longitude) / 2,
    );
    final dLng = pickup.longitude - driverPosition.longitude;
    final dLat = pickup.latitude - driverPosition.latitude;
    final heading = math.atan2(dLng, dLat);

    final mapHeight = MediaQuery.sizeOf(context).width >= 680 ? 240.0 : 185.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: mapHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF0F141C) : const Color(0xFFEAF0F7),
          border: Border.all(
            color: dark
                ? Colors.white.withValues(alpha: .08)
                : const Color(0xFFD6E0EC),
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: 14.3,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.service_dashboard',
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      color: AppColors.blue,
                      strokeWidth: 4.5,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: pickup,
                      width: 38,
                      height: 38,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.mint.withValues(alpha: .5),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.person_pin_circle_rounded,
                          color: Color(0xFF0A1426),
                          size: 20,
                        ),
                      ),
                    ),
                    Marker(
                      point: driverPosition,
                      width: 52,
                      height: 52,
                      child: _UberBikeRiderMarker(angle: heading),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF090B10).withValues(alpha: .78),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.two_wheeler_rounded,
                      color: AppColors.blue,
                      size: 14,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Simulated route',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Positioned(
              right: 8,
              bottom: 6,
              child: Text(
                '© OpenStreetMap contributors',
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.black,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UberBikeRiderMarker extends StatelessWidget {
  const _UberBikeRiderMarker({required this.angle});
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: CustomPaint(
        size: const Size(52, 52),
        painter: _BikeRiderPainter(),
      ),
    );
  }
}

class _BikeRiderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Soft ground shadow under the bike
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + 1.5, cy + 2), width: 20, height: 38),
      Paint()
        ..color = Colors.black.withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Headlight beam pointing forward (upwards at angle 0)
    final beam = Path()
      ..moveTo(cx - 3, cy - 17)
      ..lineTo(cx - 9, cy - 26)
      ..lineTo(cx + 9, cy - 26)
      ..lineTo(cx + 3, cy - 17)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFFFFF3B0).withValues(alpha: .55),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(cx - 10, cy - 26, 20, 10)),
    );

    // Front & rear tires
    final tirePaint = Paint()..color = const Color(0xFF181C24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy - 14), width: 5.5, height: 10),
        const Radius.circular(3),
      ),
      tirePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 13), width: 6.5, height: 11),
        const Radius.circular(3),
      ),
      tirePaint,
    );

    // Bike body / fairing (white/silver Uber Moto scooter)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: 10, height: 24),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFF3F6FA),
    );

    // Handlebars
    canvas.drawLine(
      Offset(cx - 9, cy - 9),
      Offset(cx + 9, cy - 9),
      Paint()
        ..color = const Color(0xFF2B333E)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Rider jacket / shoulders & arms reaching to handlebars
    final jacketPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawLine(
      Offset(cx - 6, cy + 1),
      Offset(cx - 8, cy - 8),
      Paint()
        ..color = const Color(0xFF1E293B)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(cx + 6, cy + 1),
      Offset(cx + 8, cy - 8),
      Paint()
        ..color = const Color(0xFF1E293B)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 3), width: 14, height: 11),
        const Radius.circular(5),
      ),
      jacketPaint,
    );

    // Rider helmet + visor
    canvas.drawCircle(Offset(cx, cy - 1), 6.2, Paint()..color = AppColors.mint);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy - 1), radius: 5.4),
      -math.pi * 0.8,
      math.pi * 0.6,
      false,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PreviousRideRow extends StatelessWidget {
  const _PreviousRideRow({required this.ride});
  final RideModel ride;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.blue.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(11),
        ),
        child: const Icon(
          Icons.local_taxi_rounded,
          color: AppColors.blue,
          size: 19,
        ),
      ),
      title: Text(
        ride.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${ride.subtitle} · ${DateFormat('MMM d, h:mm a').format(ride.time)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.muted, fontSize: 11),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.mint.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          ride.status,
          style: const TextStyle(
            color: AppColors.mint,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _UberLoadingSkeleton extends StatelessWidget {
  const _UberLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return const PremiumSurface(
      padding: EdgeInsets.all(18),
      child: ShimmerSkeleton(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerBox(width: 180, height: 15, borderRadius: 7),
            SizedBox(height: 14),
            ShimmerBox(width: double.infinity, height: 116, borderRadius: 16),
            SizedBox(height: 14),
            ShimmerBox(width: 160, height: 14, borderRadius: 6),
          ],
        ),
      ),
    );
  }
}
