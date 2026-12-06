import 'package:flutter/material.dart';

import 'app.dart';
import 'core/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Services.init();
  } catch (error) {
    runApp(_BootFailureApp(message: '$error'));
    return;
  }
  runApp(const MizkarApp());
}

/// اگر دیتابیس در استارت باز نشود، به‌جای صفحهٔ سفید، خطا نشان داده می‌شود.
class _BootFailureApp extends StatelessWidget {
  const _BootFailureApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'بازکردن پایگاه داده ناموفق بود',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
