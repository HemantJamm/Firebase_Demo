import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bootstrap/firebase_bootstrap.dart';
import '../services/activity_repository.dart';

final firebaseRuntimeProvider = FutureProvider<FirebaseRuntime>((ref) {
  return initializeFirebase();
});

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  final runtime = ref.watch(firebaseRuntimeProvider).requireValue;
  return ActivityRepository(firestoreReady: runtime.firestoreReady);
});

final activityFeedProvider = StreamProvider<ActivityFeed>((ref) {
  return ref.watch(activityRepositoryProvider).watchFeed();
});

final selectedUserIdProvider =
    NotifierProvider<SelectedUserController, String?>(
      SelectedUserController.new,
    );

class SelectedUserController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? userId) => state = userId;
}
