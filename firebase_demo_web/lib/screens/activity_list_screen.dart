import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../bootstrap/firebase_bootstrap.dart';
import '../providers/app_providers.dart';
import '../services/activity_repository.dart';

class ActivityListScreen extends ConsumerStatefulWidget {
  const ActivityListScreen({super.key});

  @override
  ConsumerState<ActivityListScreen> createState() => _ActivityListScreenState();
}

class _ActivityListScreenState extends ConsumerState<ActivityListScreen> {
  var _deleting = false;

  Future<void> _confirmAndDeleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete all Insight data?'),
          content: const Text(
            'This permanently removes every user session and event from '
            'Firestore. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete all'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _deleting = true);
    try {
      final deleted = await ref
          .read(activityRepositoryProvider)
          .deleteAllActivity();
      ref.read(selectedUserIdProvider.notifier).select(null);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted $deleted documents.')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final runtime = ref.watch(firebaseRuntimeProvider).requireValue;
    final feed = ref.watch(activityFeedProvider);
    final selectedUserId = ref.watch(selectedUserIdProvider);
    final canDelete = runtime.firestoreReady && !_deleting;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F4),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: feed.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _Message(
              title: 'Activity is unavailable',
              body: '$error',
              onRetry: () => ref.invalidate(activityFeedProvider),
            ),
            data: (data) {
              final groups = ActivityRepository.groupByUserThenSession(data);
              final selected = selectedUserId == null
                  ? null
                  : groups.where((g) => g.userId == selectedUserId).firstOrNull;

              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Insight Admin',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'User journeys grouped by session (app open → close).',
                              style: TextStyle(color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: canDelete &&
                                (data.events.isNotEmpty ||
                                    data.sessions.isNotEmpty)
                            ? _confirmAndDeleteAll
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(
                            color: canDelete &&
                                    (data.events.isNotEmpty ||
                                        data.sessions.isNotEmpty)
                                ? Colors.redAccent
                                : Colors.grey.shade400,
                          ),
                        ),
                        icon: _deleting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.delete_outline),
                        label: Text(_deleting ? 'Deleting…' : 'Delete all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _StatusBanner(runtime: runtime),
                  const SizedBox(height: 20),
                  if (groups.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: _Message(
                        title: 'No sessions yet',
                        body: data.events.isEmpty && data.sessions.isEmpty
                            ? 'Use the user app, then background/close it '
                                '(or tap Upload journey now) so the session '
                                'lands here.'
                            : 'Loaded ${data.events.length} events and '
                                '${data.sessions.length} sessions from '
                                'Firestore, but none could be grouped. Check '
                                'the browser console for parse errors.',
                      ),
                    )
                  else ...[
                    Text(
                      'Users (${groups.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: selectedUserId == null,
                          onSelected: (_) => ref
                              .read(selectedUserIdProvider.notifier)
                              .select(null),
                        ),
                        for (final group in groups)
                          FilterChip(
                            label: Text(
                              '${group.userName} (${group.sessionCount} sess)',
                            ),
                            selected: selectedUserId == group.userId,
                            onSelected: (_) => ref
                                .read(selectedUserIdProvider.notifier)
                                .select(group.userId),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (selected == null)
                      for (final group in groups) ...[
                        _UserCard(group: group),
                        const SizedBox(height: 12),
                      ]
                    else
                      _UserCard(group: selected, expanded: true),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.runtime});

  final FirebaseRuntime runtime;

  @override
  Widget build(BuildContext context) {
    final color = runtime.isConnected
        ? const Color(0xFF0F6E56)
        : const Color(0xFF9A6700);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            runtime.status.label,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(runtime.message),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.group, this.expanded = false});

  final UserActivityGroup group;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final sessions = expanded ? group.sessions : group.sessions.take(2).toList();
    final time = DateFormat('MMM d, h:mm a');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E8E6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFF0F6E56),
                child: Text(
                  group.userName.characters.first,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${group.userId} · ${group.platform} · '
                      '${group.sessionCount} sessions · ${group.eventCount} events',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final sessionActivity in sessions) ...[
            _SessionBlock(activity: sessionActivity, time: time),
            const SizedBox(height: 10),
          ],
          if (!expanded && group.sessions.length > sessions.length)
            Text(
              '+ ${group.sessions.length - sessions.length} more sessions. Select this user to expand.',
              style: TextStyle(color: Colors.grey.shade700),
            ),
        ],
      ),
    );
  }
}

class _SessionBlock extends StatelessWidget {
  const _SessionBlock({required this.activity, required this.time});

  final SessionActivity activity;
  final DateFormat time;

  @override
  Widget build(BuildContext context) {
    final session = activity.session;
    final duration = session.duration;
    final durationLabel = duration.inMinutes >= 1
        ? '${duration.inMinutes} min'
        : '${duration.inSeconds}s';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAF8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3E8E6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Session ${session.sessionId}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${time.format(session.startedAt.toLocal())} → '
            '${time.format(session.endedAt.toLocal())} · $durationLabel · '
            '${activity.events.length} events',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
          ),
          if (session.journeySteps.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              session.journeySteps.join(' → '),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 8),
          for (final event in activity.events)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.sentence),
                  Text(
                    [
                      event.eventLabel,
                      event.screenName,
                      time.format(event.eventTime.toLocal()),
                    ].join(' · '),
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, this.onRetry});

  final String title;
  final String body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}
