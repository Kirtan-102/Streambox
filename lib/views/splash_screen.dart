import 'package:flutter/material.dart';
import '../core/constants/app_config.dart';
import '../core/theme/app_theme.dart';

/// Shown briefly while Firebase checks if a user is already logged in.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_circle_fill,
                size: 80, color: AppTheme.accent),
            const SizedBox(height: 16),
            Text(
              AppConfig.appName.toUpperCase(),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Stream anywhere',
                style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 32),
            const CircularProgressIndicator(color: AppTheme.accent),
          ],
        ),
      ),
    );
  }
}
