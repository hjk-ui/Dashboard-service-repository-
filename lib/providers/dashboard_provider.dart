import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final selectedCity = ref.watch(weatherCityProvider);
  await Future<void>.delayed(const Duration(milliseconds: 450));
  return WeatherModel(
    location: selectedCity ?? 'Chandigarh',
    temperature: 24,
    feelsLike: 25,
    high: 27,
    low: 16,
    description: 'Partly cloudy',
    code: 2,
    humidity: 56,
    windSpeed: 8,
    updatedAt: DateTime.now(),
  );
});
