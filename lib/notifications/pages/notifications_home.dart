import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/tool_page.dart';
import '../../shared/models/app_entry.dart';
import '../services/notifications_service.dart';
import '../models/app_notification.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/row_buttons.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fields.dart';
import '../../shared/widgets/toggle_box.dart';
import '../../shared/utils/app_theme.dart';
import '../../shared/utils/date_formats.dart';

class _NotificationFormResult {
  final String title;
  final String body;
  final NotificationScheduleType scheduleType;
  final TimeOfDay time;
  final Set<int> weekdays;
  final bool enabled;
  final bool vibrateEnabled;
  final bool soundEnabled;

  const _NotificationFormResult({
    required this.title,
    required this.body,
    required this.scheduleType,
    required this.time,
    required this.weekdays,
    required this.enabled,
    required this.vibrateEnabled,
    required this.soundEnabled,
  });
}

/// Short name of [weekday], 1 for Monday to 7 for Sunday.
String _weekdayLabel(BuildContext context, int weekday) => t(
  context,
  const [
    'weekday_mon',
    'weekday_tue',
    'weekday_wed',
    'weekday_thu',
    'weekday_fri',
    'weekday_sat',
    'weekday_sun',
  ][weekday - 1],
);

TimeOfDay _timeOf(AppNotification notification) => TimeOfDay(
  hour: notification.timeMinutes ~/ 60,
  minute: notification.timeMinutes % 60,
);

class NotificationsHome extends StatefulWidget {
  const NotificationsHome({super.key});

  @override
  State<NotificationsHome> createState() => _NotificationsHomeState();
}

class _NotificationsHomeState extends State<NotificationsHome> {
  Future<void> _createNotification() async {
    final result = await _openNotificationEditor();
    if (result == null) return;

    final timeMinutes = result.time.hour * 60 + result.time.minute;
    final notification = AppNotification(
      notificationId: NotificationsService.generateNotificationId(),
      title: result.title.trim(),
      body: result.body.trim(),
      enabled: result.enabled,
      scheduleType: result.scheduleType,
      timeMinutes: timeMinutes,
      weekdays: result.weekdays.toList()..sort(),
      vibrateEnabled: result.vibrateEnabled,
      soundEnabled: result.soundEnabled,
    );

    await NotificationsService.upsert(notification);
  }

  Future<void> _editNotification(AppNotification existing) async {
    final result = await _openNotificationEditor(
      _NotificationFormResult(
        title: existing.title,
        body: existing.body,
        scheduleType: existing.scheduleType,
        time: _timeOf(existing),
        weekdays: existing.weekdays.toSet(),
        enabled: existing.enabled,
        vibrateEnabled: existing.vibrateEnabled,
        soundEnabled: existing.soundEnabled,
      ),
    );
    if (result == null) return;

    final timeMinutes = result.time.hour * 60 + result.time.minute;
    final updated = existing.copyWith(
      title: result.title.trim(),
      body: result.body.trim(),
      enabled: result.enabled,
      scheduleType: result.scheduleType,
      timeMinutes: timeMinutes,
      weekdays: result.weekdays.toList()..sort(),
      vibrateEnabled: result.vibrateEnabled,
      soundEnabled: result.soundEnabled,
    );

    await NotificationsService.upsert(updated);
  }

  Future<void> _deleteNotification(AppNotification notification) async {
    final confirmed = await askToConfirm(
      context,
      title: t(context, 'notifications_delete_title'),
      content: Text(t(context, 'notifications_delete_message')),
      action: t(context, 'delete'),
      style: ConfirmStyle.delete,
    );

    if (confirmed != true) return;
    await NotificationsService.delete(notification);
  }

  Future<_NotificationFormResult?> _openNotificationEditor([
    _NotificationFormResult? initial,
  ]) => showDialog<_NotificationFormResult>(
    context: context,
    builder: (_) => _NotificationEditorDialog(initial: initial),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ToolPage(
      title: t(context, 'notifications_title'),
      appId: AvailableApps.notifications,
      onDataManagementClosed: () => setState(() {}),
      body: FutureBuilder(
        future: NotificationsService.openBox(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          return ValueListenableBuilder(
            valueListenable: NotificationsService.box.listenable(),
            builder: (context, Box<AppNotification> box, _) {
              final items = box.values.toList()
                ..sort((a, b) => b.lastModified.compareTo(a.lastModified));

              if (items.isEmpty) {
                return EmptyState(
                  icon: Icons.notifications_none,
                  text: t(context, 'notifications_empty_body'),
                );
              }

              return ListView.builder(
                padding: pagePadding(context, below: belowAddButton),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final n = items[index];
                  final selectedDays = (n.weekdays.toList()..sort())
                      .map((d) => _weekdayLabel(context, d))
                      .join(', ');
                  final timeStr = formatClock(context, _timeOf(n));
                  final scheduleLabel =
                      n.scheduleType == NotificationScheduleType.daily
                      ? t(context, 'notifications_schedule_daily')
                      : t(context, 'notifications_schedule_weekly');

                  return AppCard(
                    onTap: () => _editNotification(n),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LabelledText(
                                label: n.title,
                                text: n.body,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 8),
                              // Schedule: Daily/Weekly · Weekdays · Time
                              Text(
                                n.scheduleType ==
                                        NotificationScheduleType.weekly
                                    ? '$scheduleLabel · $selectedDays · $timeStr'
                                    : '$scheduleLabel · $timeStr',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            Switch(
                              value: n.enabled,
                              onChanged: (value) async {
                                await NotificationsService.upsert(
                                  n.copyWith(enabled: value),
                                );
                              },
                            ),
                            DeleteButton(
                              onPressed: () => _deleteNotification(n),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNotification,
        tooltip: t(context, 'notifications_add'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _NotificationEditorDialog extends StatefulWidget {
  final _NotificationFormResult? initial;

  const _NotificationEditorDialog({required this.initial});

  @override
  State<_NotificationEditorDialog> createState() =>
      _NotificationEditorDialogState();
}

class _NotificationEditorDialogState extends State<_NotificationEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late NotificationScheduleType _scheduleType;
  late TimeOfDay _time;
  late Set<int> _weekdays;
  late bool _enabled;
  late bool _vibrateEnabled;
  late bool _soundEnabled;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initial?.title ?? '');
    _bodyController = TextEditingController(text: widget.initial?.body ?? '');
    _scheduleType =
        widget.initial?.scheduleType ?? NotificationScheduleType.daily;
    _time = widget.initial?.time ?? const TimeOfDay(hour: 8, minute: 0);
    _weekdays = widget.initial?.weekdays.toSet() ?? <int>{};
    _enabled = widget.initial?.enabled ?? true;
    _vibrateEnabled = widget.initial?.vibrateEnabled ?? true;
    _soundEnabled = widget.initial?.soundEnabled ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  bool _isValid() {
    if (_titleController.text.trim().isEmpty) return false;
    if (_scheduleType == NotificationScheduleType.weekly && _weekdays.isEmpty) {
      return false;
    }
    return true;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null) return;
    setState(() {
      _time = picked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWeekly = _scheduleType == NotificationScheduleType.weekly;

    return EditDialog(
      title: t(
        context,
        widget.initial == null
            ? 'notifications_add'
            : 'notifications_edit_title',
      ),
      onSave: _isValid()
          ? () => Navigator.of(context).pop(
              _NotificationFormResult(
                title: _titleController.text,
                body: _bodyController.text,
                scheduleType: _scheduleType,
                time: _time,
                weekdays: _weekdays,
                enabled: _enabled,
                vibrateEnabled: _vibrateEnabled,
                soundEnabled: _soundEnabled,
              ),
            )
          : null,
      children: [
        AppTextField(
          controller: _titleController,
          label: t(context, 'notifications_field_title'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _bodyController,
          label: t(context, 'notifications_field_body'),
        ),
        const SizedBox(height: 16),
        ChoiceField(
          label: t(context, 'notifications_field_schedule'),
          value: _scheduleType,
          choices: [
            Choice(
              NotificationScheduleType.daily,
              t(context, 'notifications_schedule_daily'),
            ),
            Choice(
              NotificationScheduleType.weekly,
              t(context, 'notifications_schedule_weekly'),
            ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _scheduleType = value);
          },
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _pickTime,
          icon: const Icon(Icons.access_time),
          label: Text(
            '${t(context, 'notifications_field_time')}: '
            '${formatClock(context, _time)}',
          ),
        ),
        const SizedBox(height: 12),
        if (isWeekly) ...[
          FieldLabel(t(context, 'notifications_field_weekdays')),
          const SizedBox(height: 8),
          ToggleBoxes(
            values: const [
              DateTime.monday,
              DateTime.tuesday,
              DateTime.wednesday,
              DateTime.thursday,
              DateTime.friday,
              DateTime.saturday,
              DateTime.sunday,
            ],
            selected: _weekdays,
            nameOf: (day) => _weekdayLabel(context, day),
            onToggle: (day) => setState(() {
              if (!_weekdays.remove(day)) _weekdays.add(day);
            }),
          ),
          const SizedBox(height: 12),
        ],
        SwitchRow(
          title: t(context, 'notifications_field_enabled'),
          value: _enabled,
          onChanged: (v) => setState(() => _enabled = v),
        ),
        const SizedBox(height: 8),
        FieldLabel(t(context, 'notifications_alert_settings')),
        // On iOS the phone's own settings decide it, not the app
        if (defaultTargetPlatform != TargetPlatform.iOS)
          SwitchRow(
            title: t(context, 'notifications_field_vibrate'),
            value: _vibrateEnabled,
            onChanged: (v) => setState(() => _vibrateEnabled = v),
          ),
        SwitchRow(
          title: t(context, 'notifications_field_sound'),
          value: _soundEnabled,
          onChanged: (v) => setState(() => _soundEnabled = v),
        ),
        if (!_isValid()) ...[
          const SizedBox(height: 8),
          Text(
            t(
              context,
              isWeekly && _weekdays.isEmpty
                  ? 'notifications_validation_weekdays'
                  : 'notifications_validation_title',
            ),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
