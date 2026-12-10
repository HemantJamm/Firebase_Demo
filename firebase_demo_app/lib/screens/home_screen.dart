import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../widgets/insight_scaffold.dart';
import 'hotel/hotel_search_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  var _logged = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (_tabs.indexIsChanging) {
        return;
      }
      final labels = ['Hotels', 'Flight', 'Activity'];
      ref
          .read(analyticsServiceProvider)
          .log(
            user: ref.read(sessionProvider),
            eventName: 'select_category',
            eventLabel: 'Opened ${labels[_tabs.index]} tab',
            screenName: 'Home',
            category: labels[_tabs.index].toLowerCase(),
          );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _logOpen());
  }

  Future<void> _logOpen() async {
    if (_logged) {
      return;
    }
    _logged = true;
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: 'screen_view',
          eventLabel: 'Opened Home',
          screenName: 'Home',
        );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: SectionHeader(
            'Explore',
            subtitle:
                'Book hotels with demo inventory. Flights & activities soon.',
          ),
        ),
        const SizedBox(height: 12),
        TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Hotels'),
            Tab(text: 'Flight'),
            Tab(text: 'Activity'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: const [
              _HotelsHomeTab(),
              _ComingSoonTab(
                title: 'Flights',
                body: 'Flight booking is not enabled in this demo.',
              ),
              _ComingSoonTab(
                title: 'Activities',
                body: 'Activity booking is not enabled in this demo.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HotelsHomeTab extends ConsumerWidget {
  const _HotelsHomeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(bookingProvider);
    final query = draft.query;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const HotelHeroCard(
          color: Color(0xFF0F6E56),
          title: 'Find your stay',
          subtitle: 'Search demo hotels and complete a full booking journey.',
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hotel search',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text('Destination: ${query.destination}'),
                Text(
                  'Guests: ${query.guests.adults} adults · '
                  '${query.guests.children} children · '
                  '${query.guests.rooms} room(s)',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    ref
                        .read(analyticsServiceProvider)
                        .log(
                          user: ref.read(sessionProvider),
                          eventName: 'begin_checkout',
                          eventLabel: 'Started hotel search',
                          screenName: 'Home',
                          category: 'hotel',
                        );
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HotelSearchScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('Search hotels'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ComingSoonTab extends StatelessWidget {
  const _ComingSoonTab({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return EmptyState(title: '$title coming soon', body: body);
  }
}
