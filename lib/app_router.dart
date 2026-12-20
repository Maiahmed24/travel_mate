
import 'package:go_router/go_router.dart';

import 'welcome_screen.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'destination_details_screen.dart';
import 'ai_chat_screen.dart';
import 'booking_screen.dart';
import 'bookings_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const AuthScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/destination',
      builder: (context, state) {
        final country = state.extra as Map<String, dynamic>;
        return DestinationDetailsScreen(country: country);
      },
    ),
    GoRoute(
      path: '/assistant',
      builder: (context, state) => const AiChatScreen(),
    ),
    GoRoute(
      path: '/booking',
      builder: (context, state) {
        final data = state.extra as Map<String, dynamic>;
        return BookingScreen(data: data);
      },
    ),
    GoRoute(
      path: '/bookings',
      builder: (context, state) => const BookingsScreen(),
    ),
  ],
);
