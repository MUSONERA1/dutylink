import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'my_duties_api.dart';
import 'my_duties_models.dart';

/// When to be reminded about duties: the evening before and one hour before.
class ReminderSettingsScreen extends ConsumerWidget {
  const ReminderSettingsScreen({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    ReminderSettings s,
  ) async {
    try {
      await ref.read(myDutiesApiProvider).setReminderSettings(s);
      ref.invalidate(reminderSettingsProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(reminderSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.remindersTitle)),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (s) => ListView(
          children: [
            SwitchListTile(
              key: const Key('evening-switch'),
              title: Text(l10n.remindersEvening),
              subtitle: Text(l10n.remindersEveningHelp),
              value: s.eveningEnabled,
              onChanged: (v) =>
                  _save(context, ref, s.copyWith(eveningEnabled: v)),
            ),
            ListTile(
              key: const Key('evening-hour'),
              enabled: s.eveningEnabled,
              title: Text(l10n.remindersEveningAt),
              trailing: DropdownButton<int>(
                value: s.eveningHour,
                onChanged: s.eveningEnabled
                    ? (h) => _save(context, ref, s.copyWith(eveningHour: h))
                    : null,
                items: [
                  for (var h = 0; h < 24; h++)
                    DropdownMenuItem(
                      value: h,
                      child: Text('${h.toString().padLeft(2, '0')}:00'),
                    ),
                ],
              ),
            ),
            SwitchListTile(
              key: const Key('hour-switch'),
              title: Text(l10n.remindersHour),
              subtitle: Text(l10n.remindersHourHelp),
              value: s.hourBeforeEnabled,
              onChanged: (v) =>
                  _save(context, ref, s.copyWith(hourBeforeEnabled: v)),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.remindersNote),
            ),
          ],
        ),
      ),
    );
  }
}
