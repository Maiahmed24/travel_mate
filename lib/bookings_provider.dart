import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Booking {
  final String id;
  final String type; // restaurant, hotel, attraction
  final String placeName;
  final String country;
  final String guestName;
  final int guests;
  final String details; // dates / time summary

  const Booking({
    required this.id,
    required this.type,
    required this.placeName,
    required this.country,
    required this.guestName,
    required this.guests,
    required this.details,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'placeName': placeName,
    'country': country,
    'guestName': guestName,
    'guests': guests,
    'details': details,
  };

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'hotel',
      placeName: json['placeName']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      guestName: json['guestName']?.toString() ?? '',
      guests: (json['guests'] as num?)?.toInt() ?? 1,
      details: json['details']?.toString() ?? '',
    );
  }
}

final bookingsProvider =
AsyncNotifierProvider<BookingsNotifier, List<Booking>>(
  BookingsNotifier.new,
);

class BookingsNotifier extends AsyncNotifier<List<Booking>> {
  static const String storageKey = 'my_bookings';

  @override
  Future<List<Booking>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(storageKey) ?? [];

    final bookings = <Booking>[];

    for (final item in saved) {
      try {
        final decoded = jsonDecode(item);

        if (decoded is Map) {
          bookings.add(Booking.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {
        // Skip any broken saved item.
      }
    }

    return bookings;
  }

  Future<void> addBooking(Booking booking) async {
    final current = await future;
    final updated = [booking, ...current];

    state = AsyncData(updated);
    await _save(updated);
  }

  Future<void> removeBooking(String id) async {
    final current = await future;
    final updated = current.where((item) => item.id != id).toList();

    state = AsyncData(updated);
    await _save(updated);
  }

  Future<void> _save(List<Booking> bookings) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      storageKey,
      bookings.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }
}
