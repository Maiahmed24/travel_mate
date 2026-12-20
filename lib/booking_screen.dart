import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'bookings_provider.dart';

class BookingScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> data;

  const BookingScreen({super.key, required this.data});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final TextEditingController nameController = TextEditingController();

  DateTime? date; // check-in for hotels
  DateTime? endDate; // check-out for hotels
  TimeOfDay? time; // restaurants only
  int guests = 2;
  bool saving = false;

  String get placeName => widget.data['name']?.toString() ?? 'Place';
  String get type => widget.data['type']?.toString() ?? 'hotel';
  String get country => widget.data['country']?.toString() ?? '';

  bool get isHotel => type == 'hotel';
  bool get isRestaurant => type == 'restaurant';

  String formatDate(DateTime d) {
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  Future<void> pickDate({required bool isEnd}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final first = isEnd && date != null
        ? date!.add(const Duration(days: 1))
        : today;

    final picked = await showDatePicker(
      context: context,
      initialDate: first,
      firstDate: first,
      lastDate: today.add(const Duration(days: 730)),
    );

    if (picked == null) return;

    setState(() {
      if (isEnd) {
        endDate = picked;
      } else {
        date = picked;

        if (endDate != null && !endDate!.isAfter(picked)) {
          endDate = null;
        }
      }
    });
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 20, minute: 0),
    );

    if (picked != null) {
      setState(() {
        time = picked;
      });
    }
  }

  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> confirmBooking() async {
    final guestName = nameController.text.trim();

    if (guestName.isEmpty) {
      showError('Please enter your name.');
      return;
    }

    if (date == null) {
      showError(isHotel ? 'Please choose a check-in date.' : 'Please choose a date.');
      return;
    }

    if (isHotel && endDate == null) {
      showError('Please choose a check-out date.');
      return;
    }

    if (isRestaurant && time == null) {
      showError('Please choose a time.');
      return;
    }

    final String details;

    if (isHotel) {
      final nights = endDate!.difference(date!).inDays;
      details = '${formatDate(date!)} to ${formatDate(endDate!)} '
          '($nights ${nights == 1 ? 'night' : 'nights'})';
    } else if (isRestaurant) {
      details = '${formatDate(date!)} at ${time!.format(context)}';
    } else {
      details = formatDate(date!);
    }

    setState(() {
      saving = true;
    });

    final booking = Booking(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: type,
      placeName: placeName,
      country: country,
      guestName: guestName,
      guests: guests,
      details: details,
    );

    await ref.read(bookingsProvider.notifier).addBooking(booking);

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    context.pop();

    messenger.showSnackBar(
      SnackBar(content: Text('Booking confirmed at $placeName!')),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = isHotel
        ? 'Book a room'
        : isRestaurant
        ? 'Reserve a table'
        : 'Reserve a visit';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                placeName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF183B4E),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                country,
                style: const TextStyle(color: Colors.blueGrey),
              ),
              const SizedBox(height: 24),
              const Text(
                'Your name',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Enter your name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isHotel ? 'Check-in' : 'Date',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _pickerButton(
                icon: Icons.calendar_today_outlined,
                label: date == null ? 'Choose a date' : formatDate(date!),
                onPressed: () => pickDate(isEnd: false),
              ),
              if (isHotel) ...[
                const SizedBox(height: 20),
                const Text(
                  'Check-out',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                _pickerButton(
                  icon: Icons.event_available_outlined,
                  label: endDate == null
                      ? 'Choose a date'
                      : formatDate(endDate!),
                  onPressed: date == null
                      ? null
                      : () => pickDate(isEnd: true),
                ),
              ],
              if (isRestaurant) ...[
                const SizedBox(height: 20),
                const Text(
                  'Time',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                _pickerButton(
                  icon: Icons.access_time,
                  label: time == null
                      ? 'Choose a time'
                      : time!.format(context),
                  onPressed: pickTime,
                ),
              ],
              const SizedBox(height: 20),
              Text(
                isHotel ? 'Guests' : 'People',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton.outlined(
                    onPressed: guests > 1
                        ? () => setState(() => guests--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      '$guests',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: guests < 10
                        ? () => setState(() => guests++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: saving ? null : confirmBooking,
                  child: const Text('Confirm booking'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'This is a demo booking. It is saved on your device only '
                    'and is not sent to the place.',
                style: TextStyle(fontSize: 12, color: Colors.blueGrey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pickerButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Align(
          alignment: Alignment.centerLeft,
          child: Text(label),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(16),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
