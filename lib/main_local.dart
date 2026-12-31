import 'package:flutter/material.dart';

import 'config/dependencies.dart';
import 'main.dart';

/// Entry point for local/offline development using simulated repositories
/// (`providersLocal`) backed by the encrypted local cache.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    IoTCompanionApp(
      providers: providersLocal(
        useEncryptedDiskCache: true,
        simulatedDelay: const Duration(milliseconds: 250),
      ),
    ),
  );
}
