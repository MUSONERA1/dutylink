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
    default:
      return n.type.replaceAll('_', ' ');
  }
}

IconData notificationIcon(String type) => switch (type) {
  'duty_assigned' => Icons.event_available,
  'duty_reminder' => Icons.alarm,
  'needs_replacement' => Icons.error_outline,
  _ => Icons.notifications_none,
};

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            child: Text(
              l10n.notificationsMarkAll,
              style: const TextStyle(color: white),
            ),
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
                for (final n in all)
                  ListTile(
                    key: Key('notification-${n.id}'),
                    leading: Icon(
                      notificationIcon(n.type),
                      color: n.unread ? navy : textDark.withValues(alpha: 0.5),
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
                        ? const Icon(Icons.circle, size: 10, color: navy)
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
              ],
            ),
          );
        },
      ),
    );
  }
}
