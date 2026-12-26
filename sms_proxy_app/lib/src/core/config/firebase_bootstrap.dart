import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../firebase_options.dart';

/// Validates that a Realtime Database URL is explicitly configured over HTTPS.
///
/// Regional RTDB instances (such as `europe-west1`) MUST be passed explicitly
/// to [FirebaseDatabase.instanceFor] so the SDK connects to the correct shard.
String validateDatabaseUrl(String? rawUrl) {
  final trimmed = rawUrl?.trim() ?? '';
  if (trimmed.isEmpty) {
    throw StateError(
      'Firebase Realtime Database URL is missing in DefaultFirebaseOptions.',
    );
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      !uri.host.endsWith('.firebasedatabase.app') &&
          !uri.host.endsWith('.firebaseio.com')) {
    throw StateError('Invalid Firebase Realtime Database URL: $trimmed');
  }
  return trimmed;
}

/// Container holding initialized Firebase handles injected into Riverpod.
final class FirebaseHandles {
  const FirebaseHandles({required this.app, required this.databaseUrl});

  final FirebaseApp app;
  final String databaseUrl;

  FirebaseDatabase get database =>
      FirebaseDatabase.instanceFor(app: app, databaseURL: databaseUrl);
}

/// Initializes Firebase once using the gitignored FlutterFire options file and
/// validates the configured Realtime Database URL.
Future<FirebaseHandles> initializeFirebase() async {
  final options = DefaultFirebaseOptions.currentPlatform;
  final databaseUrl = validateDatabaseUrl(options.databaseURL);
  final app = Firebase.apps.isNotEmpty
      ? Firebase.app()
      : await Firebase.initializeApp(options: options);
  return FirebaseHandles(app: app, databaseUrl: databaseUrl);
}
