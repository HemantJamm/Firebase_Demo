import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

/// Loads Firebase options for the configured project `fir-demo-cb0de`.
FirebaseOptions? loadFirebaseOptions() => DefaultFirebaseOptions.currentPlatform;
