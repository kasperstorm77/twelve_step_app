import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/ritual_item.dart';
import '../services/morning_randomizer_source.dart';
import '../services/morning_ritual_service.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/platform_helper.dart';
import 'morning_ritual_definition_kind.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/row_buttons.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fields.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/utils/app_theme.dart';

class MorningRitualSettingsTab extends StatefulWidget {
  const MorningRitualSettingsTab({super.key});

  @override
  State<MorningRitualSettingsTab> createState() =>
      MorningRitualSettingsTabState();
}

class MorningRitualSettingsTabState extends State<MorningRitualSettingsTab> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: MorningRitualService.ritualItemsBox.listenable(),
      builder: (context, Box<RitualItem> box, _) {
        final items = MorningRitualService.getActiveRitualItems();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                t(context, 'morning_ritual_settings_desc'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? EmptyState(
                      icon: Icons.playlist_add,
                      text: t(context, 'morning_ritual_no_items'),
                    )
                  : ReorderableListView.builder(
                      padding: pagePadding(
                        context,
                        top: 0,
                        below: belowAddButton,
                      ),
                      itemCount: items.length,
                      onReorderItem: (oldIndex, newIndex) {
                        MorningRitualService.reorderRitualItems(
                          oldIndex,
                          newIndex,
                        );
                      },
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final prayer = t(context, 'morning_ritual_type_prayer');
                        return AppCard(
                          key: ValueKey(item.id),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // The name has the whole width, and the buttons
                              // a line of their own.
                              Row(
                                spacing: 12,
                                children: [
                                  Icon(
                                    item.type == RitualItemType.timer
                                        ? Icons.timer
                                        : Icons.menu_book,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                  Expanded(
                                    child: Text(
                                      item.name,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyLarge,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const SizedBox(width: 36),
                                  Expanded(
                                    child: Text(
                                      item.type == RitualItemType.timer
                                          ? '${t(context, 'morning_ritual_type_timer')} - ${item.formattedDuration}'
                                          : MorningRandomizerContract.isRandomized(
                                              item.randomizerSourceId,
                                            )
                                          ? '$prayer - ${t(context, 'morning_ritual_just_for_today')}'
                                          : prayer,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                  EditButton(
                                    onPressed: () => showItemDialog(item: item),
                                  ),
                                  DeleteButton(
                                    onPressed: () => _deleteItem(item),
                                  ),
                                  DragHandle(index: index),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  /// Edits [item], or adds one. The page's add button calls it too.
  void showItemDialog({RitualItem? item}) {
    final isEdit = item != null;
    final nameController = TextEditingController(text: item?.name ?? '');
    final prayerTextController = TextEditingController(
      text: item?.prayerText ?? '',
    );
    final minutesController = TextEditingController(
      text: ((item?.durationSeconds ?? 300) ~/ 60).toString(),
    );
    final secondsController = TextEditingController(
      text: ((item?.durationSeconds ?? 0) % 60).toString().padLeft(2, '0'),
    );
    var selectedKind = item == null
        ? MorningRitualDefinitionKind.timer
        : MorningRitualDefinitionKind.fromItem(item);

    var vibrateEnabled = item?.vibrateEnabled ?? true;
    var soundEnabled = item?.soundEnabled ?? true;
    String? soundId = item?.soundId;
    var isNameMissing = false;
    // Emotional Sobriety refuses a whole backup containing two randomized
    // definitions, so keep the choice visible but unavailable when one exists.
    final hasAnotherJustForToday = MorningRitualService.getAllRitualItems().any(
      (other) =>
          other.id != item?.id &&
          other.randomizerSourceId ==
              MorningRandomizerContract.justForTodaySourceId,
    );

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => EditDialog(
          title: t(
            context,
            isEdit ? 'morning_ritual_edit_item' : 'morning_ritual_add_item',
          ),
          onSave: () async {
            if (nameController.text.trim().isEmpty) {
              setDialogState(() => isNameMissing = true);
              return;
            }

            final durationMinutes = int.tryParse(minutesController.text) ?? 0;
            final durationSeconds = int.tryParse(secondsController.text) ?? 0;
            final totalSeconds = (durationMinutes * 60) + durationSeconds;

            // Only a prayer can draw from a reading source, and Emotional
            // Sobriety rejects a backup carrying two of them.
            final persistedType = selectedKind.persistedType;
            // Null is the default sound.
            final chosenSound =
                selectedKind == MorningRitualDefinitionKind.timer
                ? soundId
                : null;
            final wantsRandomizer =
                selectedKind == MorningRitualDefinitionKind.justForToday;
            if (wantsRandomizer &&
                MorningRitualService.getAllRitualItems().any(
                  (other) =>
                      other.id != item?.id &&
                      other.randomizerSourceId ==
                          MorningRandomizerContract.justForTodaySourceId,
                )) {
              showNotice(
                ScaffoldMessenger.of(context),
                (context) => t(context, 'morning_ritual_just_for_today_single'),
              );
              return;
            }

            if (isEdit) {
              final updated = item.copyWith(
                name: nameController.text.trim(),
                type: persistedType,
                durationSeconds:
                    selectedKind == MorningRitualDefinitionKind.timer
                    ? totalSeconds
                    : null,
                prayerText: selectedKind == MorningRitualDefinitionKind.prayer
                    ? prayerTextController.text
                    : null,
                clearPrayerText:
                    selectedKind != MorningRitualDefinitionKind.prayer,
                vibrateEnabled:
                    selectedKind == MorningRitualDefinitionKind.timer
                    ? vibrateEnabled
                    : true,
                soundEnabled: selectedKind == MorningRitualDefinitionKind.timer
                    ? soundEnabled
                    : true,
                soundId: chosenSound,
                clearSoundId: chosenSound == null,
                randomizerSourceId: selectedKind.randomizerSourceId,
                clearRandomizerSourceId: !wantsRandomizer,
              );
              await MorningRitualService.updateRitualItem(updated);
            } else {
              final newItem = RitualItem(
                name: nameController.text.trim(),
                type: persistedType,
                durationSeconds:
                    selectedKind == MorningRitualDefinitionKind.timer
                    ? totalSeconds
                    : null,
                prayerText: selectedKind == MorningRitualDefinitionKind.prayer
                    ? prayerTextController.text
                    : null,
                vibrateEnabled:
                    selectedKind == MorningRitualDefinitionKind.timer
                    ? vibrateEnabled
                    : true,
                soundEnabled: selectedKind == MorningRitualDefinitionKind.timer
                    ? soundEnabled
                    : true,
                soundId: chosenSound,
                randomizerSourceId: selectedKind.randomizerSourceId,
              );
              await MorningRitualService.addRitualItem(newItem);
            }

            if (!dialogContext.mounted) return;
            Navigator.of(dialogContext).pop();
          },
          children: [
            AppTextField(
              controller: nameController,
              label: t(context, 'morning_ritual_item_name'),
              hint: t(context, 'morning_ritual_item_name_hint'),
              error: isNameMissing
                  ? t(context, 'morning_ritual_name_required')
                  : null,
              onChanged: (_) => setDialogState(() => isNameMissing = false),
            ),
            const SizedBox(height: 16),
            ChoiceField(
              label: t(context, 'morning_ritual_item_type'),
              value: selectedKind,
              choices: [
                for (final kind in MorningRitualDefinitionKind.values)
                  Choice(
                    kind,
                    t(context, kind.labelKey),
                    icon: kind == MorningRitualDefinitionKind.timer
                        ? Icons.timer
                        : Icons.menu_book,
                    isEnabled:
                        kind != MorningRitualDefinitionKind.justForToday ||
                        !hasAnotherJustForToday,
                  ),
              ],
              onChanged: (value) {
                if (value == null || value == selectedKind) return;
                setDialogState(() {
                  selectedKind = value;
                  if (value == MorningRitualDefinitionKind.justForToday &&
                      nameController.text.trim().isEmpty) {
                    isNameMissing = false;
                    nameController.text = t(
                      context,
                      'morning_ritual_just_for_today',
                    );
                  }
                });
              },
            ),
            if (hasAnotherJustForToday &&
                selectedKind != MorningRitualDefinitionKind.justForToday) ...[
              const SizedBox(height: 8),
              Text(
                t(context, 'morning_ritual_just_for_today_single'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            if (selectedKind == MorningRitualDefinitionKind.timer) ...[
              FieldLabel(t(context, 'morning_ritual_duration')),
              const SizedBox(height: 12),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: minutesController,
                      isNumber: true,
                      label: t(context, 'morning_ritual_minutes'),
                    ),
                  ),
                  const Text(':'),
                  Expanded(
                    child: AppTextField(
                      controller: secondsController,
                      isNumber: true,
                      label: t(context, 'morning_ritual_seconds'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FieldLabel(t(context, 'morning_ritual_alarm_settings')),
              SwitchRow(
                title: t(context, 'morning_ritual_alarm_vibrate'),
                value: vibrateEnabled,
                onChanged: (v) => setDialogState(() => vibrateEnabled = v),
              ),
              SwitchRow(
                title: t(context, 'morning_ritual_alarm_sound'),
                value: soundEnabled,
                onChanged: (v) => setDialogState(() {
                  soundEnabled = v;
                  if (!v) soundId = null;
                }),
              ),
              // flutter_ringtone_player is android/ios only, so the choice
              // below has no effect on desktop — say so rather than let the
              // timer end in silence.
              if (soundEnabled && PlatformHelper.isDesktop)
                Text(
                  t(context, 'morning_ritual_alarm_sound_desktop_note'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              if (soundEnabled) ...[
                const SizedBox(height: 12),
                ChoiceField<String>(
                  label: t(context, 'morning_ritual_alarm_sound_choice'),
                  value: soundId,
                  choices: [
                    for (final (id, name) in const [
                      (null, 'default'),
                      ('system_default_notification', 'notification'),
                      ('system_default_alarm', 'alarm'),
                      ('system_default_ringtone', 'ringtone'),
                    ])
                      Choice(
                        id,
                        t(context, 'morning_ritual_alarm_sound_$name'),
                      ),
                  ],
                  onChanged: (value) => setDialogState(() => soundId = value),
                ),
              ],
            ],
            if (selectedKind == MorningRitualDefinitionKind.justForToday)
              Text(
                t(context, 'morning_ritual_just_for_today_help'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (selectedKind == MorningRitualDefinitionKind.prayer)
              AppTextField(
                controller: prayerTextController,
                label: t(context, 'morning_ritual_prayer_text'),
                hint: t(context, 'morning_ritual_prayer_text_hint'),
                minLines: 5,
                maxLines: 5,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteItem(RitualItem item) async {
    final confirmed = await askToConfirm(
      context,
      title: t(context, 'morning_ritual_delete_item'),
      content: Text(
        t(
          context,
          'morning_ritual_delete_confirm',
        ).replaceAll('%name%', item.name),
      ),
      action: t(context, 'delete'),
      style: ConfirmStyle.delete,
    );
    if (confirmed == true) await MorningRitualService.deleteRitualItem(item.id);
  }
}
