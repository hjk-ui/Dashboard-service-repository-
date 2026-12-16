import 'dart:convert';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;

import '../models/weather_model.dart';

final weatherCityProvider = NotifierProvider<WeatherCityController, String?>(
  WeatherCityController.new,
);

class WeatherCityController extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String city) => state = city.trim().isEmpty ? null : city.trim();
  void useDevice() => state = null;
}

final weatherProvider = FutureProvider<WeatherModel>((ref) async {
  final refreshTimer = Timer.periodic(const Duration(minutes: 10), (_) {
    ref.invalidateSelf();
  });
  ref.onDispose(refreshTimer.cancel);
  final selectedCity = ref.watch(weatherCityProvider);
  double latitude;
  double longitude;
  String location;
  if (selectedCity != null) {
    final search = await http
        .get(
          Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
            'name': selectedCity,
            'count': '1',
            'language': 'en',
            'format': 'json',
          }),
        )
        .timeout(const Duration(seconds: 12));
    if (search.statusCode != 200) {
      throw StateError('Could not search for that city. Try again.');
    }
    final results =
        (jsonDecode(search.body) as Map<String, dynamic>)['results']
            as List<dynamic>?;
    if (results == null || results.isEmpty) {
      throw StateError('City not found. Try a nearby city.');
    }
    final place = results.first as Map<String, dynamic>;
    latitude = (place['latitude'] as num).toDouble();
    longitude = (place['longitude'] as num).toDouble();
    location = place['name'] as String? ?? selectedCity;
  } else {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError(
        'Location services are off. Turn them on or choose a city.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError('Location access is off. Allow it or choose a city.');
    }
    Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) {
        throw StateError(
          'Could not get your location. Try again or choose a city.',
        );
      }
      position = last;
    }
    latitude = position.latitude;
    longitude = position.longitude;
    location =
        'Near ${latitude.toStringAsFixed(2)}°, ${longitude.toStringAsFixed(2)}°';
    try {
      final places = await Geocoding()
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 5));
      if (places.isNotEmpty) {
        location =
            places.first.locality ??
            places.first.subAdministrativeArea ??
            location;
      }
    } catch (_) {}
  }
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '$latitude',
    'longitude': '$longitude',
    'current': 'temperature_2m,apparent_temperature,weather_code,relative_humidity_2m,wind_speed_10m',
    'hourly': 'temperature_2m,weather_code',
    'forecast_hours': '8',
    'daily': 'temperature_2m_max,temperature_2m_min',
    'forecast_days': '1',
    'timezone': 'auto',
  });
  final response = await http.get(uri).timeout(const Duration(seconds: 12));
  if (response.statusCode != 200) {
    throw StateError('Weather service is unavailable. Try again.');
  }
  final json = jsonDecode(response.body) as Map<String, dynamic>;
  final current = json['current'] as Map<String, dynamic>;
  final daily = json['daily'] as Map<String, dynamic>;
  final code = (current['weather_code'] as num).toInt();
  final hourly = json['hourly'] as Map<String, dynamic>?;
  final times = hourly?['time'] as List<dynamic>? ?? [];
  final temperatures = hourly?['temperature_2m'] as List<dynamic>? ?? [];
  final codes = hourly?['weather_code'] as List<dynamic>? ?? [];
  final hours = <HourlyWeather>[];
  for (
    var i = 0;
    i < times.length && i < temperatures.length && i < codes.length && i < 6;
    i++
  ) {
    hours.add(
      HourlyWeather(
        time: DateTime.parse(times[i] as String),
        temperature: (temperatures[i] as num).toDouble(),
        code: (codes[i] as num).toInt(),
      ),
    );
  }
  return WeatherModel(
    updatedAt: DateTime.now(),
    location: location,
    temperature: (current['temperature_2m'] as num).toDouble(),
    feelsLike: (current['apparent_temperature'] as num).toDouble(),
    high: (daily['temperature_2m_max'] as List).first.toDouble(),
    low: (daily['temperature_2m_min'] as List).first.toDouble(),
    description: weatherDescription(code),
    code: code,
    humidity: (current['relative_humidity_2m'] as num?)?.toInt(),
    windSpeed: (current['wind_speed_10m'] as num?)?.toDouble(),
    hourly: hours,
  );
});
String weatherDescription(int code) {
  if (code == 0) return 'Clear sky';
  if (code <= 3) return 'Partly cloudy';
  if (code <= 48) return 'Foggy';
  if (code <= 67) return 'Rainy';
  if (code <= 77) return 'Snowy';
  if (code <= 82) return 'Showers';
  if (code <= 86) return 'Snow showers';
  return 'Thunderstorm';
}
