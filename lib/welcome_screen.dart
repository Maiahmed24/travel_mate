
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              const Center(
                child: Icon(
                  Icons.travel_explore,
                  size: 100,
                  color: Color(0xFF176B87),
                ),
              ),
              const SizedBox(height: 35),
              const Text(
                'Explore the world with Travel Mate!',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF183B4E),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Discover amazing destinations, check the weather '
                    'and plan your next adventure with Travel Mate.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.blueGrey,
                  height: 1.6,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    context.go('/login');
                  },
                  child: const Text(
                    'Get Started',
                    style: TextStyle(fontSize: 17),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
