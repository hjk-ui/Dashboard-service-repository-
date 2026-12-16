import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/ride_model.dart';

const _defaultPickup = LatLng(30.7333, 76.7794);

class DriverWaypoint {
  const DriverWaypoint({
    required this.location,
    required this.distance,
    required this.etaMinutes,
    required this.progress,
    required this.position,
  });

  final String location;
  final String distance;
  final int etaMinutes;
  final double progress;
  final LatLng position;
}

class UberOverview {
  const UberOverview({
    required this.etaMinutes,
    required this.productName,
    required this.fareEstimate,
    required this.driverName,
    required this.driverRating,
    required this.vehicleInfo,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.recentRide,
    required this.previousRides,
  });

  final int etaMinutes;
  final String productName;
  final String fareEstimate;
  final String driverName;
  final String driverRating;
  final String vehicleInfo;
  final String pickupLabel;
  final String dropoffLabel;
  final RideModel recentRide;
  final List<RideModel> previousRides;

  String get etaLabel => '$etaMinutes min away · $productName';
}

class _WaypointOffset {
  const _WaypointOffset({
    required this.location,
    required this.distance,
    required this.etaMinutes,
    required this.progress,
    required this.dLat,
    required this.dLng,
  });

  final String location;
  final String distance;
  final int etaMinutes;
  final double progress;
  final double dLat;
  final double dLng;
}

const _waypointOffsets = [
  _WaypointOffset(
    location: 'Sector 17 Plaza',
    distance: '1.2 km away',
    etaMinutes: 4,
    progress: 0.16,
    dLat: 0.0085,
    dLng: -0.0095,
  ),
  _WaypointOffset(
    location: 'Madhya Marg',
    distance: '850 m away',
    etaMinutes: 3,
    progress: 0.38,
    dLat: 0.0058,
    dLng: -0.0064,
  ),
  _WaypointOffset(
    location: 'Sector 22 Market',
    distance: '450 m away',
    etaMinutes: 2,
    progress: 0.62,
    dLat: 0.0032,
    dLng: -0.0035,
  ),
  _WaypointOffset(
    location: 'Near Aroma Chowk',
    distance: '180 m away',
    etaMinutes: 1,
    progress: 0.84,
    dLat: 0.0014,
    dLng: -0.0014,
  ),
  _WaypointOffset(
    location: 'Arriving at pickup',
    distance: 'Outside now',
    etaMinutes: 1,
    progress: 0.96,
    dLat: 0.0003,
    dLng: -0.0003,
  ),
];

/// Resolves the user's real GPS location when available, falling back to a default city center.
final uberPickupLocationProvider = FutureProvider<LatLng>((ref) async {
  try {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return _defaultPickup;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return _defaultPickup;
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 4),
      ),
    );
    return LatLng(pos.latitude, pos.longitude);
  } catch (_) {
    return _defaultPickup;
  }
});

List<LatLng> uberRoutePoints(LatLng pickup) => [
  for (final wp in _waypointOffsets)
    LatLng(pickup.latitude + wp.dLat, pickup.longitude + wp.dLng),
  pickup,
];

final uberProvider = FutureProvider<UberOverview>((ref) async {
  await Future<void>.delayed(const Duration(milliseconds: 650));
  final now = DateTime.now();
  return UberOverview(
    etaMinutes: 2,
    productName: 'Uber Moto',
    fareEstimate: '₹65–₹85',
    driverName: 'Arjun Sharma',
    driverRating: '4.9',
    vehicleInfo: 'Honda Activa · PB 01 C 4821',
    pickupLabel: 'Current Location',
    dropoffLabel: 'Elante Mall',
    recentRide: RideModel(
      title: 'Uber Moto · 2 min away',
      subtitle: 'Bike pickup nearby · Est. ₹65–₹85',
      time: now.subtract(const Duration(minutes: 4)),
      status: 'On the way',
    ),
    previousRides: [
      RideModel(
        title: 'Elante Mall',
        subtitle: 'Uber Moto · ₹82',
        time: now.subtract(const Duration(hours: 18)),
        status: 'Completed',
      ),
      RideModel(
        title: 'Chandigarh Airport',
        subtitle: 'UberX · ₹410',
        time: now.subtract(const Duration(days: 2)),
        status: 'Completed',
      ),
      RideModel(
        title: 'IT Park Phase 2',
        subtitle: 'Uber Moto · ₹58',
        time: now.subtract(const Duration(days: 5)),
        status: 'Completed',
      ),
    ],
  );
});

/// Emits updated driver bike location waypoints periodically to simulate live Uber tracking.
final uberDriverLocationProvider = StreamProvider<DriverWaypoint>((ref) {
  final pickup =
      ref.watch(uberPickupLocationProvider).asData?.value ?? _defaultPickup;
  DriverWaypoint buildWaypoint(int i) {
    final wp = _waypointOffsets[i];
    return DriverWaypoint(
      location: wp.location,
      distance: wp.distance,
      etaMinutes: wp.etaMinutes,
      progress: wp.progress,
      position: LatLng(pickup.latitude + wp.dLat, pickup.longitude + wp.dLng),
    );
  }

  var index = 0;
  return Stream<DriverWaypoint>.multi((controller) {
    controller.add(buildWaypoint(index));
    final timer = Timer.periodic(const Duration(seconds: 3), (_) {
      index = (index + 1) % _waypointOffsets.length;
      controller.add(buildWaypoint(index));
    });
    controller.onCancel = timer.cancel;
  });
});
