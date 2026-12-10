import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/app_providers.dart';
import 'screens/home_screen.dart';
import 'screens/my_trips_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/wishlist_screen.dart';

class InsightUserApp extends ConsumerStatefulWidget {
  const InsightUserApp({super.key});

  @override
  ConsumerState<InsightUserApp> createState() => _InsightUserAppState();
}

class _InsightUserAppState extends ConsumerState<InsightUserApp>
    with WidgetsBindingObserver {
  var _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final analytics = ref.read(analyticsServiceProvider);
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        analytics.flushToServer(finalize: false);
      case AppLifecycleState.detached:
        analytics.flushToServer(finalize: true);
      case AppLifecycleState.resumed:
        final user = ref.read(sessionProvider);
        if (analytics.activeSession == null) {
          analytics.startSession(user);
        }
    }
  }

  Future<void> _onTabSelected(int value) async {
    setState(() => _index = value);
    final labels = ['Home', 'Wishlist', 'My Trips', 'Profile'];
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: 'screen_view',
          eventLabel: 'Opened ${labels[value]} tab',
          screenName: labels[value],
        );
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      HomeScreen(),
      WishlistScreen(),
      MyTripsScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Wishlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.luggage_outlined),
            selectedIcon: Icon(Icons.luggage),
            label: 'My Trips',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class AppBootstrap extends ConsumerWidget {
  const AppBootstrap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runtime = ref.watch(firebaseRuntimeProvider);
    return runtime.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not start. $error'),
          ),
        ),
      ),
      data: (_) {
        final session = ref.watch(sessionReadyProvider);
        return session.when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (error, _) => Scaffold(
            body: Center(child: Text('Could not start session. $error')),
          ),
          data: (_) => const InsightUserApp(),
        );
      },
    );
  }
}
