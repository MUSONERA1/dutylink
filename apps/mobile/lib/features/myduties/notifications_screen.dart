import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'my_duties_api.dart';
import 'my_duties_models.dart';

/// Plain-language text for one notification.
String notificationText(AppLocalizations l10n, AppNotification n) {
  final p = n.payload;
  final first = (p['first'] as Map?)?.cast<String, dynamic>();
  switch (n.type) {
    case 'duty_assigned':
      return l10n.notifAssigned(
        (p['group_name'] as String?) ?? '',
        (p['count'] as num?)?.toInt() ?? 0,
        first == null ? '' : '${first['post']} · ${first['shift']}',
        (first?['when'] as String?) ?? '',
      );
    case 'duty_reminder':
      final what = '${p['post']} · ${p['shift']} (${p['when']})';
      return p['kind'] == 'HOUR'
          ? l10n.notifReminderHour(what, (p['group_name'] as String?) ?? '')
          : l10n.notifReminderEvening(what, (p['group_name'] as String?) ?? '');
    case 'needs_replacement':
      return l10n.notifNeedsReplacement;
    case 'task_assigned':
      return l10n.notifTaskAssigned((p['task'] as String?) ?? '');
    case 'task_week':
      final fmt = DateFormat.MMMEd(l10n.localeName);
      final days = ((p['dates'] as List?) ?? const [])
          .map((e) => fmt.format(DateTime.parse(e as String)))
          .join(', ');
      return l10n.notifTaskWeek((p['task'] as String?) ?? '', days);
    case 'task_accepted':
      return l10n.notifTaskAccepted(
        (p['name'] as String?) ?? '',
        (p['task'] as String?) ?? '',
      );
    case 'task_today':
      return l10n.notifTaskToday((p['task'] as String?) ?? '');
    case 'task_overdue':
      return l10n.notifTaskOverdue((p['task'] as String?) ?? '');
    case 'task_reminder':
      return l10n.notifTaskReminder((p['task'] as String?) ?? '');
    case 'task_done':
      return l10n.notifTaskDone(
        (p['by'] as String?) ?? '',
        (p['task'] as String?) ?? '',
      );
    case 'task_needs_reassign':
      return l10n.notifTaskNeedsReassign(
        (p['task'] as String?) ?? '',
        (p['date'] as String?) ?? '',
      );
    case 'task_reopened':
      return l10n.notifTaskReopened;
    case 'swap_request':
      return l10n.notifSwapRequest(
        (p['from'] as String?) ?? '',
        '${p['post']} · ${p['shift']}',
      );
    case 'swap_answered':
      return l10n.notifSwapAnswered(
        p['accepted'] == true ? l10n.answerApproved : l10n.answerRejected,
      );
    case 'swap_waiting':
      return l10n.notifSwapWaiting;
    case 'schedule_revised':
      final changes = ((p['changes'] as List?) ?? const [])
          .cast<Map<String, dynamic>>();
      final what = changes
          .map(
            (c) => c['kind'] == 'ADDED'
                ? l10n.revisedAdded(
                    '${c['post']} · ${c['shift']} (${c['when']})',
                  )
                : l10n.revisedRemoved(
                    '${c['post']} · ${c['shift']} (${c['when']})',
                  ),
          )
          .join('; ');
      return l10n.notifScheduleRevised(
        (p['schedule_name'] as String?) ?? '',
        (p['revision'] as num?)?.toInt() ?? 0,
        what,
      );
    case 'request_new':
      return l10n.notifRequestNew(
        (p['name'] as String?) ?? '',
        switch (p['kind']) {
          'SICK' => l10n.statusSick,
          'BREAK' => l10n.statusBreak,
          _ => (p['type_name'] as String?) ?? '',
        },
      );
    case 'request_decided':
      return l10n.notifRequestDecided(
        p['approved'] == true ? l10n.answerApproved : l10n.answerRejected,
        p['comment'] == null ? '' : ' "${p['comment']}"',
      );
    case 'request_received':
      return l10n.notifRequestReceived((p['type_name'] as String?) ?? '');
    case 'request_feedback':
      return l10n.notifRequestFeedback(
        (p['name'] as String?) ?? '',
        (p['type_name'] as String?) ?? '',
        (p['body'] as String?) ?? '',
      );
    case 'request_back':
      return l10n.notifRequestBack((p['name'] as String?) ?? '');
    case 'request_ended':
      return l10n.notifRequestEnded;
    case 'library_published':
      return l10n.notifLibraryPublished((p['title'] as String?) ?? '');
    case 'library_updated':
      return l10n.notifLibraryUpdated((p['title'] as String?) ?? '');
    case 'library_removed':
      return l10n.notifLibraryRemoved((p['title'] as String?) ?? '');
    case 'joint_invited':
      return l10n.notifJointInvited(
        (p['host_group'] as String?) ?? '',
        (p['schedule_name'] as String?) ?? '',
      );
    case 'announcement_received':
      return l10n.notifAnnouncementReceived(
        (p['group_name'] as String?) ?? '',
        (p['title'] as String?) ?? '',
      );
    case 'group.join_request':
      return l10n.notifJoinRequest(
        (p['name'] as String?) ?? '',
        (p['group_name'] as String?) ?? '',
      );
    case 'group.join_approved':
      return l10n.notifJoinApproved;
    case 'group_announcement':
      return l10n.notifGroupAnnouncement(
        (p['group_name'] as String?) ?? '',
        (p['title'] as String?) ?? '',
      );
    default:
      return n.type.replaceAll('_', ' ');
  }
}

IconData notificationIcon(String type) => switch (type) {
  'duty_assigned' => Icons.event_available,
  'duty_reminder' => Icons.alarm,
  'needs_replacement' => Icons.error_outline,
  'swap_request' || 'swap_answered' || 'swap_waiting' => Icons.swap_horiz,
  'schedule_revised' => Icons.update,
  'task_assigned' ||
  'task_reminder' ||
  'task_today' ||
  'task_week' ||
  'task_accepted' ||
  'task_reopened' => Icons.task_alt,
  'task_overdue' || 'task_needs_reassign' => Icons.assignment_late_outlined,
  'task_done' => Icons.assignment_turned_in_outlined,
  'request_new' || 'request_back' => Icons.inbox_outlined,
  'group.join_request' || 'group.join_approved' => Icons.how_to_reg_outlined,
  'request_decided' || 'request_ended' => Icons.fact_check_outlined,
  'request_received' => Icons.mark_email_read_outlined,
  'request_feedback' => Icons.rate_review_outlined,
  'announcement_received' || 'group_announcement' => Icons.campaign_outlined,
  'library_published' ||
  'library_updated' ||
  'library_removed' => Icons.assignment_outlined,
  'joint_invited' => Icons.handshake_outlined,
  _ => Icons.notifications_none,
};

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// Swiped away: gone from the list at once, while the server is told.
  final _gone = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(notificationsProvider);
    final locale = Localizations.localeOf(context).toString();
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          TextButton(
            key: const Key('mark-all-read'),
            onPressed: () async {
              try {
                await ref.read(myDutiesApiProvider).markRead(null);
                ref.invalidate(notificationsProvider);
              } catch (e) {
                if (context.mounted) showError(context, e);
              }
            },
            child: Text(l10n.notificationsMarkAll),
          ),
          IconButton(
            key: const Key('notifications-delete-all'),
            tooltip: l10n.notificationsDeleteAll,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () async {
              final ok = await confirm(
                context,
                title: l10n.notificationsDeleteAllTitle,
                body: l10n.notificationsDeleteAllBody,
                confirmLabel: l10n.delete,
                destructive: true,
              );
              if (!ok) return;
              try {
                await ref.read(myDutiesApiProvider).deleteNotifications(null);
                ref.invalidate(notificationsProvider);
              } catch (e) {
                if (context.mounted) showError(context, e);
              }
            },
          ),
        ],
      ),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (all) {
          if (all.isEmpty) {
            return Center(child: Text(l10n.notificationsEmpty));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(notificationsProvider.future),
            child: ListView(
              children: [
                for (final n in all.where((n) => !_gone.contains(n.id)))
                  // Swipe a notification away to delete it.
                  Dismissible(
                    key: ValueKey('dismiss-${n.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: statusBad,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_outline, color: onBrand),
                    ),
                    onDismissed: (_) async {
                      setState(() => _gone.add(n.id));
                      try {
                        await ref.read(myDutiesApiProvider).deleteNotifications(
                          [n.id],
                        );
                      } catch (e) {
                        if (context.mounted) showError(context, e);
                      }
                      ref.invalidate(notificationsProvider);
                    },
                    child: ListTile(
                      key: Key('notification-${n.id}'),
                      leading: Icon(
                        notificationIcon(n.type),
                        color: n.unread
                            ? navy
                            : textDark.withValues(alpha: 0.5),
                      ),
                      title: Text(
                        notificationText(l10n, n),
                        style: TextStyle(
                          fontWeight: n.unread
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                      subtitle: Text(
                        DateFormat.MMMd(
                          locale,
                        ).add_Hm().format(n.createdAt.toLocal()),
                      ),
                      trailing: n.unread
                          ? Icon(Icons.circle, size: 10, color: navy)
                          : null,
                      onTap: n.unread
                          ? () async {
                              await ref.read(myDutiesApiProvider).markRead([
                                n.id,
                              ]);
                              ref.invalidate(notificationsProvider);
                            }
                          : null,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
