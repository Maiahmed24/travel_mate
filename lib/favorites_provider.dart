
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final favoritesProvider =
AsyncNotifierProvider<FavoritesNotifier, List<Map<String, dynamic>>>(
  FavoritesNotifier.new,
);

class FavoritesNotifier extends AsyncNotifier<List<Map<String, dynamic>>> {
  static const String storageKey = 'favorite_countries';

  @override
  Future<List<Map<String, dynamic>>> build() async {
    final prefs = await SharedPreferences.getInstance();

    final savedFavorites = prefs.getStringList(storageKey) ?? [];

    final favorites = <Map<String, dynamic>>[];
    bool needsMigration = false;

    for (final item in savedFavorites) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map) {
          favorites.add(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        // دعم المفضلة القديمة المحفوظة باستخدام علامة |
        final parts = item.split('|');

        if (parts.isNotEmpty) {
          favorites.add({
            'name': parts[0],
            'capital': parts.length > 1 ? parts[1] : 'No capital',
            'flags': {
              'png': parts.length > 2 ? parts[2] : '',
            },
            'region': parts.length > 3 ? parts[3] : '',
            'alpha2Code': parts.length > 4 ? parts[4] : '',
          });

          needsMigration = true;
        }
      }
    }

    if (needsMigration) {
      await _saveFavorites(favorites);
    }

    return favorites;
  }

  Future<void> toggleFavorite(
      Map<String, dynamic> country,
      ) async {
    final currentFavorites =
        state.asData?.value ?? <Map<String, dynamic>>[];

    final countryName = country['name']?.toString() ?? '';

    final alreadyFavorite = currentFavorites.any(
          (item) => item['name'] == countryName,
    );

    final updatedFavorites = alreadyFavorite
        ? currentFavorites
        .where((item) => item['name'] != countryName)
        .toList()
        : [...currentFavorites, country];

    state = AsyncData(updatedFavorites);

    await _saveFavorites(updatedFavorites);
  }

  Future<void> removeFavorite(String countryName) async {
    final currentFavorites =
        state.asData?.value ?? <Map<String, dynamic>>[];

    final updatedFavorites = currentFavorites
        .where((country) => country['name'] != countryName)
        .toList();

    state = AsyncData(updatedFavorites);

    await _saveFavorites(updatedFavorites);
  }

  Future<void> _saveFavorites(
      List<Map<String, dynamic>> favorites,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    final savedFavorites = favorites.map((country) {
      return jsonEncode(country);
    }).toList();

    await prefs.setStringList(storageKey, savedFavorites);
  }
}
