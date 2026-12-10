import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options_loader.dart';

enum ConnectionStatus { connecting, connected, disconnected }

extension ConnectionStatusLabel on ConnectionStatus {
  String get label {
    switch (this) {
      case ConnectionStatus.connecting:
        return 'Connecting';
      case ConnectionStatus.connected:
        return 'Connected';
      case ConnectionStatus.disconnected:
        return 'Disconnected';
    }
  }
}

class FirebaseRuntime {
  const FirebaseRuntime({
    required this.status,
    required this.message,
    required this.analyticsReady,
    required this.firestoreReady,
    this.authUid,
  });

  final ConnectionStatus status;
  final String message;
  final bool analyticsReady;
  final bool firestoreReady;
  final String? authUid;

  bool get isConnected => status == ConnectionStatus.connected;
}

Future<FirebaseRuntime> initializeFirebase() async {
  final options = loadFirebaseOptions();
  if (options == null) {
    return const FirebaseRuntime(
      status: ConnectionStatus.disconnected,
      message:
          'Firebase configuration was not found. Activity will not be uploaded.',
      analyticsReady: false,
      firestoreReady: false,
    );
  }

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
  } catch (error) {
    return FirebaseRuntime(
      status: ConnectionStatus.disconnected,
      message: 'Firebase could not start. $error',
      analyticsReady: false,
      firestoreReady: false,
    );
  }

  try {
    final credential = await FirebaseAuth.instance.signInAnonymously();
    return FirebaseRuntime(
      status: ConnectionStatus.connected,
      message: 'Connected. User activity is uploaded to analytics_logs.',
      analyticsReady: true,
      firestoreReady: true,
      authUid: credential.user?.uid,
    );
  } catch (error) {
    return FirebaseRuntime(
      status: ConnectionStatus.disconnected,
      message: 'Could not sign in. Firestore uploads are blocked. $error',
      analyticsReady: true,
      firestoreReady: false,
    );
  }
}
