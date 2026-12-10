import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bootstrap/firebase_bootstrap.dart';
import '../data/catalog.dart';
import '../providers/app_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  var _logged = false;
  var _flushing = false;

  @override
  void initState() {
    super.initState();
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
          eventLabel: 'Opened Profile',
          screenName: 'Profile',
        );
  }

  Future<void> _flushNow() async {
    setState(() => _flushing = true);
    await ref
        .read(analyticsServiceProvider)
        .flushToServer(finalize: false);
    if (!mounted) {
      return;
    }
    setState(() => _flushing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Session journey uploaded to Firestore.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider);
    final runtime = ref.watch(firebaseRuntimeProvider).requireValue;
    final analytics = ref.watch(analyticsServiceProvider);
    final events = analytics.localEvents;
    final session = analytics.activeSession;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text(
          'Profile',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFF0F6E56),
              child: Text(
                user.name.characters.first,
                style: const TextStyle(color: Colors.white),
              ),
            ),
            title: Text(user.name),
            subtitle: Text('${user.tier} · ${user.platform} · ${user.id}'),
          ),
        ),
        const SizedBox(height: 8),
        Text('Connection: ${runtime.status.label}'),
        Text(runtime.message, style: TextStyle(color: Colors.grey.shade700)),
        if (session != null) ...[
          const SizedBox(height: 8),
          Text(
            'Active session ${session.sessionId}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
          Text(
            'Events cached locally: ${session.events.length}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: const Text(
              'Live admin sync',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              ref.watch(liveAdminSyncProvider)
                  ? 'ON — every action is sent to the admin panel now.'
                  : 'OFF — data stays on device until app exit/start or upload.',
            ),
            value: ref.watch(liveAdminSyncProvider),
            onChanged: runtime.firestoreReady
                ? (value) async {
                    final messenger = ScaffoldMessenger.of(context);
                    await ref
                        .read(liveAdminSyncProvider.notifier)
                        .setEnabled(value);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          value
                              ? 'Live admin sync enabled.'
                              : 'Live admin sync disabled. Flushing on exit/start only.',
                        ),
                      ),
                    );
                  }
                : null,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.tonal(
          onPressed: _flushing ? null : _flushNow,
          child: Text(_flushing ? 'Uploading…' : 'Upload journey now'),
        ),
        const SizedBox(height: 18),
        const Text('Active user', style: TextStyle(fontWeight: FontWeight.w800)),
        RadioGroup<String>(
          groupValue: user.id,
          onChanged: (id) {
            if (id == null) {
              return;
            }
            final persona = Catalog.users.firstWhere((u) => u.id == id);
            ref.read(sessionProvider.notifier).select(persona);
          },
          child: Column(
            children: [
              for (final persona in Catalog.users)
                RadioListTile<String>(
                  value: persona.id,
                  title: Text(persona.name),
                  subtitle: Text('${persona.tier} · ${persona.platform}'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Platform for events',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final platform in const ['Android', 'iOS', 'Web'])
              ChoiceChip(
                label: Text(platform),
                selected: user.platform == platform,
                onSelected: (_) =>
                    ref.read(sessionProvider.notifier).setPlatform(platform),
              ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Cached journey (this session)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (events.isEmpty)
          Text(
            'No activity yet. Browse hotels to build a journey.',
            style: TextStyle(color: Colors.grey.shade700),
          )
        else
          for (final event in events.take(20))
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(event.eventLabel),
              subtitle: Text(
                [
                  event.screenName,
                  if (event.itemName != null) event.itemName,
                  event.eventTime.toLocal().toString().substring(0, 16),
                ].join(' · '),
              ),
            ),
      ],
    );
  }
}
