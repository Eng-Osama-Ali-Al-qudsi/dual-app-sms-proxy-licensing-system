import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app/app.dart';
import 'src/core/config/firebase_bootstrap.dart';
import 'src/core/di/firebase_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseHandles = await initializeFirebase();
  runApp(
    ProviderScope(
      overrides: [firebaseHandlesProvider.overrideWithValue(firebaseHandles)],
      child: const SmsProxyApp(),
    ),
  );
}
