class WeatherModel {
  const WeatherModel({
    required this.location,
    required this.temperature,
    required this.feelsLike,
    required this.high,
    required this.low,
    required this.description,
    required this.code,
    this.updatedAt,
    this.humidity,
    this.windSpeed,
    this.hourly = const [],
  });
  final String location;
  final double temperature, feelsLike, high, low;
  final String description;
  final int code;
  final DateTime? updatedAt;
  final int? humidity;
  final double? windSpeed;
  final List<HourlyWeather> hourly;
}

class HourlyWeather {
  const HourlyWeather({
    required this.time,
    required this.temperature,
    required this.code,
  });
  final DateTime time;
  final double temperature;
  final int code;
}
