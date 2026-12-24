import 'package:flutter/material.dart';

/// PLACEHOLDER. Replace the body with YOUR existing payment QR screen.
/// Keep the class name QrScannerScreen, or change the import in home_screen.dart.
class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pay for VIP')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.qr_code_2, size: 160),
              const SizedBox(height: 16),
              const Text(
                  'Scan to pay. After payment, go back.\n'
                  'An admin will activate your VIP access.',
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('I have paid, go back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
