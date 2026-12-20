
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'country_provider.dart';
import 'favorites_provider.dart';
import 'favorites_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController searchController = TextEditingController();

  final List<String> categories = [
    'All',
    'Africa',
    'Americas',
    'Asia',
    'Europe',
    'Oceania',
  ];

  String selectedCategory = 'All';
  String searchQuery = '';
  int selectedIndex = 0;

  List<Map<String, dynamic>> getFavorites(
      AsyncValue<List<Map<String, dynamic>>> favoritesAsync,
      ) {
    return favoritesAsync.asData?.value ?? [];
  }

  List<Map<String, dynamic>> filterCountries(
      List<Map<String, dynamic>> countries,
      ) {
    return countries.where((country) {
      final name = country['name']?.toString().toLowerCase() ?? '';
      final capital = country['capital']?.toString().toLowerCase() ?? '';
      final region = country['region']?.toString().toLowerCase() ?? '';

      final query = searchQuery.toLowerCase();

      final matchesSearch =
          name.contains(query) || capital.contains(query);

      final matchesCategory = selectedCategory == 'All' ||
          region == selectedCategory.toLowerCase();

      return matchesSearch && matchesCategory;
    }).toList();
  }

  bool isFavorite(
      List<Map<String, dynamic>> favorites,
      String countryName,
      ) {
    return favorites.any(
          (country) => country['name'] == countryName,
    );
  }

  void toggleFavorite(Map<String, dynamic> country) {
    ref.read(favoritesProvider.notifier).toggleFavorite(country);
  }

  void openCountryDetails(Map<String, dynamic> country) {
    context.push('/destination', extra: country);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final countriesAsync = ref.watch(countriesProvider);
    final favoritesAsync = ref.watch(favoritesProvider);

    final favorites = getFavorites(favoritesAsync);

    return Scaffold(
      appBar: selectedIndex != 0
          ? null
          : AppBar(
        title: const Text(
          'Travel Mate',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              context.push('/assistant');
            },
            icon: const Icon(Icons.smart_toy_outlined),
            tooltip: 'AI Travel Assistant',
          ),
          IconButton(
            onPressed: () {
              context.push('/bookings');
            },
            icon: const Icon(Icons.confirmation_number_outlined),
            tooltip: 'My bookings',
          ),
          IconButton(
            onPressed: () {
              ref.invalidate(countriesProvider);
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh destinations',
          ),
        ],
      ),
      body: selectedIndex == 0
          ? buildExploreScreen(countriesAsync, favorites)
          : favoritesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Could not load favorites.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  ref.invalidate(favoritesProvider);
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
        data: (favoriteCountries) => FavoritesScreen(
          favorites: favoriteCountries,
          onRemove: (name) {
            ref
                .read(favoritesProvider.notifier)
                .removeFavorite(name);
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favorites',
          ),
        ],
      ),
    );
  }

  Widget buildExploreScreen(
      AsyncValue<List<Map<String, dynamic>>> countriesAsync,
      List<Map<String, dynamic>> favorites,
      ) {
    return countriesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_off,
                size: 65,
                color: Colors.blueGrey,
              ),
              const SizedBox(height: 15),
              const Text(
                'Could not load destinations',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  ref.invalidate(countriesProvider);
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
      data: (countries) {
        final filteredCountries = filterCountries(countries);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: searchController,
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search countries or capitals...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                    onPressed: () {
                      searchController.clear();
                      setState(() {
                        searchQuery = '';
                      });
                    },
                    icon: const Icon(Icons.close),
                  )
                      : null,
                ),
              ),
            ),
            SizedBox(
              height: 55,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = categories[index];
                  final isSelected = selectedCategory == category;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          selectedCategory = category;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  const Text(
                    'Explore Destinations',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filteredCountries.length} countries',
                    style: const TextStyle(
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: filteredCountries.isEmpty
                  ? const Center(
                child: Text('No destinations found.'),
              )
                  : GridView.builder(
                padding: const EdgeInsets.all(10),
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.8,
                ),
                itemCount: filteredCountries.length,
                itemBuilder: (context, index) {
                  final country = filteredCountries[index];

                  final name =
                      country['name']?.toString() ?? 'Unknown';

                  final capital =
                      country['capital']?.toString() ?? 'No capital';

                  final flagUrl =
                      country['flags']?['png']?.toString() ?? '';

                  final favorite = isFavorite(favorites, name);

                  return InkWell(
                    onTap: () => openCountryDetails(country),
                    borderRadius: BorderRadius.circular(12),
                    child: Card(
                      color: Colors.white,
                      elevation: 2,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: Column(
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  Center(
                                    child: flagUrl.isNotEmpty
                                        ? Image.network(
                                      flagUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (
                                          context,
                                          error,
                                          stackTrace,
                                          ) {
                                        return const Icon(
                                          Icons.flag,
                                          size: 35,
                                        );
                                      },
                                    )
                                        : const Icon(
                                      Icons.flag,
                                      size: 35,
                                    ),
                                  ),
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints:
                                      const BoxConstraints(),
                                      onPressed: () {
                                        toggleFavorite(country);
                                      },
                                      icon: Icon(
                                        favorite
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        color: favorite
                                            ? Colors.red
                                            : Colors.blueGrey,
                                        size: 19,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              capital,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.blueGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
