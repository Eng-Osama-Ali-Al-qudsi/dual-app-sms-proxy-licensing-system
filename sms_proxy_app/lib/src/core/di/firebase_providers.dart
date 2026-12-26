import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/firebase_bootstrap.dart';

/// Overridden in `main.dart` after [initializeFirebase] completes.
/// Keeping it throw-by-default ensures widget/unit tests explicitly mock
/// Firebase instead of accidentally hitting a live project.
final firebaseHandlesProvider = Provider<FirebaseHandles>((ref) {
  throw UnimplementedError(
    'firebaseHandlesProvider must be overridden in ProviderScope.',
  );
});

final firebaseAppProvider = Provider<FirebaseApp>((ref) {
  return ref.watch(firebaseHandlesProvider).app;
});

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instanceFor(app: ref.watch(firebaseAppProvider));
});

final firebaseDatabaseProvider = Provider<FirebaseDatabase>((ref) {
  return ref.watch(firebaseHandlesProvider).database;
});
