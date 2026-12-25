import 'package:material_ui/material_ui.dart';
import 'data_management_tab.dart';
import '../localizations.dart';
import '../services/app_settings_service.dart';
import '../widgets/labelled_text.dart';
import '../widgets/app_card.dart';
import '../widgets/app_fields.dart';
import '../widgets/notice.dart';
import '../widgets/tool_page.dart';
import '../utils/app_theme.dart';
import '../utils/date_formats.dart';
import '../widgets/app_buttons.dart';

class DataManagementPage extends StatelessWidget {
  const DataManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t(context, 'settings_title')),
          bottom: AppTabBar(
            names: [
              t(context, 'data_management'),
              t(context, 'general_settings'),
            ],
          ),
        ),
        body: const SafeArea(
          top: false,
          child: TabBarView(
            children: [DataManagementTab(), GeneralSettingsTab()],
          ),
        ),
      ),
    );
  }
}

class GeneralSettingsTab extends StatefulWidget {
  const GeneralSettingsTab({super.key});

  @override
  State<GeneralSettingsTab> createState() => _GeneralSettingsTabState();
}

class _GeneralSettingsTabState extends State<GeneralSettingsTab>
    with AutomaticKeepAliveClientMixin {
  // A look at the other tab does not throw away what is not saved yet.
  @override
  bool get wantKeepAlive => true;

  bool _loadMorningRitualEnabled = false;
  // Same defaults the service uses — see AppSettingsService.
  TimeOfDay _morningStartTime = AppSettingsService.defaultMorningStartTime;
  TimeOfDay _morningEndTime = AppSettingsService.defaultMorningEndTime;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final settings = AppSettingsService.getMorningRitualSettings();
    setState(() {
      _loadMorningRitualEnabled = settings['enabled'] as bool;
      _morningStartTime = settings['startTime'] as TimeOfDay;
      _morningEndTime = settings['endTime'] as TimeOfDay;
      _hasUnsavedChanges = false;
    });
  }

  Future<void> _saveSettings() async {
    // Validate that start time is before end time
    final startMinutes = _morningStartTime.hour * 60 + _morningStartTime.minute;
    final endMinutes = _morningEndTime.hour * 60 + _morningEndTime.minute;

    if (startMinutes >= endMinutes) {
      showNotice(
        ScaffoldMessenger.of(context),
        (context) => t(context, 'morning_time_error'),
        isError: true,
      );
      return;
    }

    await AppSettingsService.saveMorningRitualSettings(
      enabled: _loadMorningRitualEnabled,
      startTime: _morningStartTime,
      endTime: _morningEndTime,
    );

    if (!mounted) return;
    setState(() {
      _hasUnsavedChanges = false;
    });
    showNotice(
      ScaffoldMessenger.of(context),
      (context) => t(context, 'settings_saved'),
    );
  }

  Future<void> _selectTime(bool isStartTime) async {
    final initialTime = isStartTime ? _morningStartTime : _morningEndTime;

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null && mounted) {
      setState(() {
        if (isStartTime) {
          _morningStartTime = picked;
        } else {
          _morningEndTime = picked;
        }
        _hasUnsavedChanges = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      padding: pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FieldLabel(t(context, 'morning_ritual_settings')),
                SwitchRow(
                  title: t(context, 'load_morning_ritual_toggle'),
                  value: _loadMorningRitualEnabled,
                  onChanged: (value) => setState(() {
                    _loadMorningRitualEnabled = value;
                    _hasUnsavedChanges = true;
                  }),
                ),
                const Divider(),
                for (final (name, time, isStart) in [
                  ('morning_start_time', _morningStartTime, true),
                  ('morning_end_time', _morningEndTime, false),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t(context, name)),
                    subtitle: Text(formatClock(context, time)),
                    trailing: const Icon(Icons.access_time),
                    enabled: _loadMorningRitualEnabled,
                    onTap: () => _selectTime(isStart),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: t(context, 'save'),
            icon: Icons.save,
            onPressed: _hasUnsavedChanges ? _saveSettings : null,
          ),
          if (_hasUnsavedChanges) ...[
            const SizedBox(height: 8),
            Text(
              t(context, 'unsaved_changes'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
