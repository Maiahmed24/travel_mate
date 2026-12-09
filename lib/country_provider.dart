import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
});

final countriesProvider =
FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final dio = ref.watch(dioProvider);

  final response = await dio.get(
    'https://countries.dev/countries',
    queryParameters: {
      'fields':
      'name,capital,region,subregion,flags,alpha2Code,'
          'population,area,languages,currencies,flag',
    },
  );

  final data = response.data;

  if (data is! List) {
    throw Exception('Invalid countries data');
  }

  final countries = data
      .map<Map<String, dynamic>>(
        (item) => Map<String, dynamic>.from(item as Map),
  )
      .toList();

  countries.sort(
        (a, b) => (a['name'] ?? '')
        .toString()
        .compareTo((b['name'] ?? '').toString()),
  );

  return countries;
});