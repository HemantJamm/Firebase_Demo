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
    required this.firestoreReady,
  });

  final ConnectionStatus status;
  final String message;
  final bool firestoreReady;

  bool get isConnected => status == ConnectionStatus.connected;
}

Future<FirebaseRuntime> initializeFirebase() async {
  final options = loadFirebaseOptions();
  if (options == null) {
    return const FirebaseRuntime(
      status: ConnectionStatus.disconnected,
      message:
          'Firebase configuration was not found. No activity can be loaded.',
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
      firestoreReady: false,
    );
  }

  try {
    await FirebaseAuth.instance.signInAnonymously();
    return const FirebaseRuntime(
      status: ConnectionStatus.connected,
      message: 'Connected to Firestore analytics_logs.',
      firestoreReady: true,
    );
  } catch (error) {
    return FirebaseRuntime(
      status: ConnectionStatus.disconnected,
      message: 'Could not sign in anonymously. $error',
      firestoreReady: false,
    );
  }
}
