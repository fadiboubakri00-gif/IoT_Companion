import 'package:flutter/material.dart';

import 'config/dependencies.dart';
import 'main.dart';

/// Entry point for local/offline development using simulated repositories
/// (`providersLocal`).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    IoTCompanionApp(
      providers: providersLocal(
        simulatedDelay: const Duration(milliseconds: 250),
      ),
    ),
  );
}
