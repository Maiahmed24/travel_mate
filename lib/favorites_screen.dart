
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FavoritesScreen extends StatelessWidget {
  final List<Map<String, dynamic>> favorites;
  final Function(String) onRemove;

  const FavoritesScreen({
    super.key,
    required this.favorites,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Favorites',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: favorites.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_border,
              size: 75,
              color: Colors.blueGrey,
            ),
            SizedBox(height: 15),
            Text(
              'No favorite destinations yet!',
              style: TextStyle(
                fontSize: 17,
                color: Colors.blueGrey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Add countries by tapping the heart icon.',
              style: TextStyle(color: Colors.blueGrey),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: favorites.length,
        itemBuilder: (context, index) {
          final country = favorites[index];

          final name =
              country['name']?.toString() ?? 'Unknown';

          final capital =
              country['capital']?.toString() ?? 'No capital';

          final flagUrl =
              country['flags']?['png']?.toString() ?? '';

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(10),
              leading: SizedBox(
                width: 65,
                height: 45,
                child: flagUrl.isNotEmpty
                    ? Image.network(
                  flagUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.flag);
                  },
                )
                    : const Icon(Icons.flag),
              ),
              title: Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(capital),
              trailing: IconButton(
                onPressed: () => onRemove(name),
                icon: const Icon(
                  Icons.favorite,
                  color: Colors.red,
                ),
              ),
              onTap: () {
                context.push('/destination', extra: country);
              },
            ),
          );
        },
      ),
    );
  }
}
