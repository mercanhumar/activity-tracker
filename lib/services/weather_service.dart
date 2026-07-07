import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/secrets.dart';

class WeatherInfo {
  final String description;
  final double tempC;

  const WeatherInfo({required this.description, required this.tempC});
}

class WeatherService {
  WeatherService._();
  static final WeatherService instance = WeatherService._();

  Future<WeatherInfo?> getCurrentWeather({
    required double lat,
    required double lng,
  }) async {
    final uri = Uri.parse(
      'https://api.openweathermap.org/data/2.5/weather'
      '?lat=$lat&lon=$lng&appid=$owmApiKey&units=metric',
    );
    final response = await http.get(uri);
    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final weatherList = data['weather'] as List<dynamic>;
    final description = weatherList.isNotEmpty
        ? (weatherList.first as Map<String, dynamic>)['main'] as String
        : '';
    final tempC = (data['main'] as Map<String, dynamic>)['temp'] as num;

    return WeatherInfo(description: description, tempC: tempC.toDouble());
  }
}
