import 'package:flutter/material.dart';

import 'config/dependencies.dart';
import 'main.dart';

/// Entry point for the remote HTTPS backend environment (`providersRemote`).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(IoTCompanionApp(providers: providersRemote()));
}
