
import 'package:dio/dio.dart';
import 'places_section.dart';
import 'package:flutter/material.dart';

class DestinationDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> country;

  const DestinationDetailsScreen({
    super.key,
    required this.country,
  });

  @override
  State<DestinationDetailsScreen> createState() =>
      _DestinationDetailsScreenState();
}

class _DestinationDetailsScreenState
    extends State<DestinationDetailsScreen> {
  final Dio dio = Dio();

  Map<String, dynamic>? weather;
  List<Map<String, dynamic>> dailyForecast = [];

  bool isWeatherLoading = true;
  String? weatherError;

  String get countryName {
    final value = widget.country['name'];

    if (value is Map) {
      return value['common']?.toString() ?? 'Unknown';
    }

    return value?.toString() ?? 'Unknown';
  }

  String get capital {
    final value = widget.country['capital'];

    if (value is List && value.isNotEmpty) {
      return value.first.toString();
    }

    if (value is String && value.isNotEmpty) {
      return value;
    }

    return 'Not available';
  }

  String get region =>
      widget.country['region']?.toString() ?? 'Not available';

  String get subregion =>
      widget.country['subregion']?.toString() ?? 'Not available';

  String get population {
    final value = widget.country['population'];

    if (value == null) return 'Not available';

    final number = int.tryParse(value.toString());

    if (number == null) return value.toString();

    return number.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ',',
    );
  }

  String get area {
    final value = widget.country['area'];

    if (value == null) return 'Not available';

    return '${value.toString()} km²';
  }

  String get languages {
    final data = widget.country['languages'];

    if (data == null) return 'Not available';

    if (data is Map) {
      final values = data.values
          .map((item) => item.toString())
          .where((item) => item.isNotEmpty)
          .toList();

      return values.isEmpty ? 'Not available' : values.join(', ');
    }

    if (data is List) {
      final values = data.map((item) {
        if (item is Map) {
          return item['name']?.toString() ??
              item['nativeName']?.toString() ??
              '';
        }

        return item.toString();
      }).where((item) => item.isNotEmpty).toList();

      return values.isEmpty ? 'Not available' : values.join(', ');
    }

    return 'Not available';
  }

  String get currencies {
    final data = widget.country['currencies'];

    if (data == null) return 'Not available';

    if (data is Map) {
      final values = <String>[];

      for (final entry in data.entries) {
        final code = entry.key.toString();
        final currency = entry.value;

        if (currency is Map) {
          final name = currency['name']?.toString() ?? '';

          values.add(
            name.isEmpty ? code : '$name ($code)',
          );
        } else {
          values.add(code);
        }
      }

      return values.isEmpty ? 'Not available' : values.join(', ');
    }

    if (data is List) {
      final values = data.map((item) {
        if (item is Map) {
          final name = item['name']?.toString() ?? '';
          final code = item['code']?.toString() ?? '';

          if (name.isEmpty) return code;
          if (code.isEmpty) return name;

          return '$name ($code)';
        }

        return item.toString();
      }).where((item) => item.isNotEmpty).toList();

      return values.isEmpty ? 'Not available' : values.join(', ');
    }

    return 'Not available';
  }

  String? get flagUrl {
    final flags = widget.country['flags'];

    if (flags is Map) {
      return flags['png']?.toString() ??
          flags['svg']?.toString();
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    fetchWeather();
  }

  Future<void> fetchWeather() async {
    if (!mounted) return;

    setState(() {
      isWeatherLoading = true;
      weatherError = null;
    });

    try {
      final locationResponse = await dio.get(
        'https://geocoding-api.open-meteo.com/v1/search',
        queryParameters: {
          'name': capital == 'Not available'
              ? countryName
              : capital,
          'count': 10,
          'language': 'en',
          'format': 'json',
        },
      );

      final responseData = locationResponse.data;

      if (responseData is! Map) {
        throw Exception('Invalid location response.');
      }

      final results = responseData['results'];

      if (results is! List || results.isEmpty) {
        throw Exception('Location was not found.');
      }

      final countryCode =
      widget.country['alpha2Code']?.toString().toUpperCase();

      Map<String, dynamic>? selectedLocation;

      for (final item in results) {
        if (item is! Map) continue;

        final result = Map<String, dynamic>.from(item);

        final resultCountryCode =
        result['country_code']?.toString().toUpperCase();

        if (countryCode != null &&
            countryCode.isNotEmpty &&
            resultCountryCode == countryCode) {
          selectedLocation = result;
          break;
        }
      }

      selectedLocation ??=
      Map<String, dynamic>.from(results.first as Map);

      final latitude = selectedLocation['latitude'];
      final longitude = selectedLocation['longitude'];

      if (latitude == null || longitude == null) {
        throw Exception('Location coordinates are unavailable.');
      }

      final weatherResponse = await dio.get(
        'https://api.open-meteo.com/v1/forecast',
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'current':
          'temperature_2m,relative_humidity_2m,'
              'apparent_temperature,weather_code,wind_speed_10m',
          'daily':
          'weather_code,temperature_2m_max,'
              'temperature_2m_min',
          'forecast_days': 7,
          'timezone': 'auto',
        },
      );

      if (!mounted) return;

      final weatherData = weatherResponse.data;

      if (weatherData is! Map ||
          weatherData['current'] is! Map ||
          weatherData['daily'] is! Map) {
        throw Exception('Invalid weather response.');
      }

      final dailyData = weatherData['daily'] as Map;

      final dates = dailyData['time'];
      final codes = dailyData['weather_code'];
      final maximums = dailyData['temperature_2m_max'];
      final minimums = dailyData['temperature_2m_min'];

      if (dates is! List ||
          codes is! List ||
          maximums is! List ||
          minimums is! List) {
        throw Exception('Invalid forecast data.');
      }

      final availableDays = [
        dates.length,
        codes.length,
        maximums.length,
        minimums.length,
      ].reduce((a, b) => a < b ? a : b);

      final forecast = List.generate(
        availableDays,
            (index) => {
          'date': dates[index],
          'code': codes[index],
          'max': maximums[index],
          'min': minimums[index],
        },
      );

      setState(() {
        weather = Map<String, dynamic>.from(
          weatherData['current'] as Map,
        );

        dailyForecast = forecast;
        isWeatherLoading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        isWeatherLoading = false;
        weatherError =
        'Could not load weather information.\n'
            '${error.message ?? ''}';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isWeatherLoading = false;
        weatherError = error.toString();
      });
    }
  }

  String weatherDescription(int? code) {
    switch (code) {
      case 0:
        return 'Clear';
      case 1:
        return 'Mainly clear';
      case 2:
        return 'Partly cloudy';
      case 3:
        return 'Cloudy';
      case 45:
      case 48:
        return 'Fog';
      case 51:
      case 53:
      case 55:
        return 'Drizzle';
      case 61:
      case 63:
      case 65:
        return 'Rain';
      case 71:
      case 73:
      case 75:
        return 'Snow';
      case 80:
      case 81:
      case 82:
        return 'Rain showers';
      case 95:
      case 96:
      case 99:
        return 'Thunderstorm';
      default:
        return 'Weather';
    }
  }

  String weatherIcon(int? code) {
    if (code == null) return '🌤️';

    if (code == 0) return '☀️';
    if (code == 1 || code == 2) return '🌤️';
    if (code == 3) return '☁️';
    if (code == 45 || code == 48) return '🌫️';
    if (code >= 51 && code <= 67) return '🌧️';
    if (code >= 71 && code <= 77) return '❄️';
    if (code >= 80 && code <= 82) return '🌦️';
    if (code >= 95) return '⛈️';

    return '🌤️';
  }

  String getWeekday(String date) {
    final parsedDate = DateTime.tryParse(date);

    if (parsedDate == null) return date;

    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return days[parsedDate.weekday - 1];
  }

  Widget weatherInfo({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            color: const Color(0xFF176B87),
            size: 25,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildWeatherSection() {
    if (isWeatherLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (weatherError != null || weather == null) {
      return Card(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const Icon(
                Icons.cloud_off,
                size: 40,
                color: Colors.blueGrey,
              ),
              const SizedBox(height: 10),
              const Text(
                'Weather information unavailable',
                textAlign: TextAlign.center,
              ),
              if (weatherError != null) ...[
                const SizedBox(height: 8),
                Text(
                  weatherError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: fetchWeather,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    final temperature =
        weather!['temperature_2m']?.toString() ?? '--';

    final feelsLike =
        weather!['apparent_temperature']?.toString() ?? '--';

    final humidity =
        weather!['relative_humidity_2m']?.toString() ?? '--';

    final wind =
        weather!['wind_speed_10m']?.toString() ?? '--';

    final code =
    (weather!['weather_code'] as num?)?.toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          color: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.wb_cloudy,
                      color: Color(0xFF176B87),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Current Weather',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF183B4E),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: fetchWeather,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  weatherIcon(code),
                  style: const TextStyle(fontSize: 55),
                ),
                const SizedBox(height: 8),
                Text(
                  '$temperature °C',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF176B87),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  weatherDescription(code),
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.blueGrey,
                  ),
                ),
                const SizedBox(height: 25),
                Row(
                  children: [
                    weatherInfo(
                      icon: Icons.thermostat,
                      title: 'Feels like',
                      value: '$feelsLike °C',
                    ),
                    weatherInfo(
                      icon: Icons.water_drop_outlined,
                      title: 'Humidity',
                      value: '$humidity%',
                    ),
                    weatherInfo(
                      icon: Icons.air,
                      title: 'Wind',
                      value: '$wind km/h',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          '7-Day Forecast',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: Color(0xFF183B4E),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: dailyForecast.isEmpty
              ? const Center(
            child: Text('Forecast is unavailable.'),
          )
              : ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: dailyForecast.length,
            itemBuilder: (context, index) {
              final day = dailyForecast[index];

              final dayCode =
              (day['code'] as num?)?.toInt();

              return Container(
                width: 105,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE5EDF0),
                  ),
                ),
                child: Column(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      getWeekday(day['date'].toString()),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      weatherIcon(dayCode),
                      style: const TextStyle(fontSize: 28),
                    ),
                    Text(
                      '${day['max']}°',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${day['min']}°',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          icon,
          color: const Color(0xFF176B87),
          size: 28,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(value),
      ),
    );
  }

  @override
  void dispose() {
    dio.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(countryName),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                height: 190,
                color: Colors.white,
                child: flagUrl != null && flagUrl!.isNotEmpty
                    ? Image.network(
                  flagUrl!,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.flag,
                      size: 90,
                    );
                  },
                )
                    : const Icon(
                  Icons.flag,
                  size: 90,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              countryName,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF183B4E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              capital,
              style: const TextStyle(
                fontSize: 17,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 25),
            buildWeatherSection(),
            const SizedBox(height: 25),
            PlacesSection(country: countryName),
            const SizedBox(height: 25),
            const Text(
              'Country Information',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF183B4E),
              ),
            ),
            const SizedBox(height: 15),
            _infoCard(
              icon: Icons.public,
              title: 'Region',
              value: region,
            ),
            _infoCard(
              icon: Icons.map_outlined,
              title: 'Subregion',
              value: subregion,
            ),
            _infoCard(
              icon: Icons.people_outline,
              title: 'Population',
              value: population,
            ),
            _infoCard(
              icon: Icons.landscape_outlined,
              title: 'Area',
              value: area,
            ),
            _infoCard(
              icon: Icons.translate,
              title: 'Languages',
              value: languages,
            ),
            _infoCard(
              icon: Icons.currency_exchange,
              title: 'Currencies',
              value: currencies,
            ),
          ],
        ),
      ),
    );
  }
}
