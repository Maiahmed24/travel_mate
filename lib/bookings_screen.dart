import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bookings_provider.dart';

class BookingsScreen extends ConsumerWidget {
  const BookingsScreen({super.key});

  IconData iconFor(String type) {
    switch (type) {
      case 'hotel':
        return Icons.hotel;
      case 'restaurant':
        return Icons.restaurant;
      default:
        return Icons.attractions;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(bookingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Bookings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: bookingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Could not load bookings.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(bookingsProvider),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
        data: (bookings) {
          if (bookings.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 75,
                    color: Colors.blueGrey,
                  ),
                  SizedBox(height: 15),
                  Text(
                    'No bookings yet!',
                    style: TextStyle(fontSize: 17, color: Colors.blueGrey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Book a hotel or a table from any destination.',
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF176B87),
                    child: Icon(iconFor(booking.type), color: Colors.white),
                  ),
                  title: Text(
                    booking.placeName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${booking.country}\n${booking.details}\n'
                        '${booking.guests} '
                        '${booking.guests == 1 ? 'guest' : 'guests'}'
                        ' - ${booking.guestName}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: 'Cancel booking',
                    onPressed: () {
                      ref
                          .read(bookingsProvider.notifier)
                          .removeBooking(booking.id);
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
