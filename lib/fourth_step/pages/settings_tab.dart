import 'dart:convert';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../fourth_step/models/inventory_entry.dart';
import '../../fourth_step/models/i_am_definition.dart';
import '../services/i_am_service.dart';
import '../services/inventory_service.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/file_dialogs.dart';
import '../../shared/services/app_settings_service.dart';
import 'i_am_dialog.dart';
import 'inventory_category_texts.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/row_buttons.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fields.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/utils/app_theme.dart';

class SettingsTab extends StatefulWidget {
  final Box<InventoryEntry> box;

  const SettingsTab({super.key, required this.box});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final _iAmService = IAmService();

  @override
  Widget build(BuildContext context) {
    final iAmBox = Hive.box<IAmDefinition>('i_am_definitions');
    final compactViewEnabled =
        AppSettingsService.getFourthStepCompactViewEnabled();

    return Scaffold(
      // Android 15 forces edge-to-edge; the body insets past the
      // gesture/navigation bar.
      body: SafeArea(
        top: false,
        child: ValueListenableBuilder(
          valueListenable: iAmBox.listenable(),
          builder: (context, Box<IAmDefinition> box, _) {
            final definitions = box.values.toList();

            return ListView(
              padding: pagePadding(context),
              children: [
                AppCard(
                  child: SwitchRow(
                    title: t(context, 'fourth_step_compact_view'),
                    description: t(context, 'fourth_step_compact_view_desc'),
                    value: compactViewEnabled,
                    onChanged: (value) async {
                      await AppSettingsService.setFourthStepCompactViewEnabled(
                        value,
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => _exportCsv(context),
                  icon: const Icon(Icons.download, size: 18),
                  label: Text(t(context, 'export_csv')),
                ),
                const SizedBox(height: 24),
                SectionTitle(t(context, 'i_am_definitions')),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () => _addIAm(box),
                  icon: const Icon(Icons.add),
                  label: Text(t(context, 'add_i_am')),
                ),
                const SizedBox(height: 6),
                if (definitions.isEmpty)
                  EmptyState(
                    icon: Icons.person_outline,
                    text: t(context, 'no_entries'),
                  ),
                for (final definition in definitions)
                  AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LabelledText(
                                label: t(context, 'i_am_name'),
                                text: definition.name,
                              ),
                              if (definition.reasonToExist?.isNotEmpty ??
                                  false) ...[
                                const SizedBox(height: 4),
                                LabelledText(
                                  label: t(context, 'reason_to_exist_optional'),
                                  text: definition.reasonToExist,
                                ),
                              ],
                            ],
                          ),
                        ),
                        EditButton(onPressed: () => _editIAm(box, definition)),
                        DeleteButton(
                          onPressed: () => _deleteIAm(context, box, definition),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _addIAm(Box<IAmDefinition> box) async {
    final added = await showIAmDialog(context);
    if (added != null) await _iAmService.addDefinition(box, added);
  }

  Future<void> _editIAm(
    Box<IAmDefinition> box,
    IAmDefinition definition,
  ) async {
    final edited = await showIAmDialog(context, definition: definition);
    if (edited != null) await _iAmService.updateDefinition(box, edited);
  }

  Future<void> _deleteIAm(
    BuildContext context,
    Box<IAmDefinition> box,
    IAmDefinition definition,
  ) async {
    // This page can be gone when the question is answered.
    final navigator = Navigator.of(context);
    int usageCount() => _iAmService.getUsageCount(widget.box, definition.id);

    if (usageCount() == 0) {
      final confirmed = await askToConfirm(
        context,
        title: t(context, 'delete_i_am'),
        content: Text(t(context, 'confirm_delete_i_am')),
        action: t(context, 'delete_i_am'),
        style: ConfirmStyle.delete,
      );
      if (confirmed != true) return;
      // A restore behind the question may have brought entries with it.
      if (usageCount() == 0) {
        await _iAmService.deleteDefinition(box, definition.id);
        return;
      }
    }

    if (!navigator.mounted) return;
    await showMessage(
      navigator.context,
      title: t(navigator.context, 'delete_i_am'),
      content: Text(
        t(navigator.context, 'cannot_delete_i_am_in_use')
            .replaceAll('%name%', definition.name)
            .replaceAll('%count%', '${usageCount()}'),
      ),
    );
  }

  /// One CSV cell. Semicolons separate, because a Danish spreadsheet expects
  /// them.
  String _escapeCsvValue(String? value) {
    if (value == null || value.isEmpty) return '';
    // A spreadsheet runs a cell that starts like this as a formula. An
    // apostrophe in front makes it text.
    final isFormula = RegExp(r'^[=+\-@\t\r]').hasMatch(value);
    if (isFormula || value.contains(RegExp(r'[;"\n\r]'))) {
      return '"${isFormula ? "'" : ''}${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  Future<void> _exportCsv(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final entries = InventoryService().getAllEntries();
      final iAmBox = Hive.box<IAmDefinition>('i_am_definitions');

      if (entries.isEmpty) {
        showNotice(messenger, (context) => t(context, 'no_entries'));
        return;
      }

      // Build CSV content with semicolon separator (European locale compatible)
      final buffer = StringBuffer();

      // Header row
      buffer.writeln(
        [
          _escapeCsvValue(t(context, 'order')),
          _escapeCsvValue(t(context, 'category')),
          _escapeCsvValue(t(context, 'field1_header')),
          _escapeCsvValue(t(context, 'i_am')),
          _escapeCsvValue(t(context, 'field2_header')),
          _escapeCsvValue(t(context, 'affect_my')),
          _escapeCsvValue(t(context, 'my_take')),
          _escapeCsvValue(t(context, 'shortcomings')),
        ].join(';'),
      );

      // Data rows
      for (final entry in entries) {
        final category = entry.effectiveCategory;
        // Get all I Am names, joined with commas within the cell
        final iAmNames = entry.effectiveIAmIds
            .map((id) => _iAmService.getNameById(iAmBox, id))
            .where((name) => name != null)
            .join(', ');

        buffer.writeln(
          [
            _escapeCsvValue(entry.order?.toString() ?? ''),
            _escapeCsvValue(t(context, category.nameKey)),
            _escapeCsvValue(entry.resentment),
            _escapeCsvValue(iAmNames),
            _escapeCsvValue(entry.reason),
            _escapeCsvValue(entry.affect),
            _escapeCsvValue(entry.part),
            _escapeCsvValue(entry.defect),
          ].join(';'),
        );
      }

      final csvString = buffer.toString();
      // Add UTF-8 BOM for proper character encoding in Excel
      final bom = [0xEF, 0xBB, 0xBF];
      final csvBytes = utf8.encode(csvString);
      final bytes = Uint8List.fromList([...bom, ...csvBytes]);
      final fileName =
          'fourth_step_export_${DateTime.now().millisecondsSinceEpoch}.csv';

      final savedPath = await saveFileWithDialog(
        dialogTitle: t(context, 'export_csv'),
        fileName: fileName,
        bytes: bytes,
      );

      if (savedPath != null) {
        if (!context.mounted) return;
        showNotice(
          messenger,
          (context) => '${t(context, 'csv_saved')}: $savedPath',
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      showNotice(messenger, (context) => '${t(context, 'export_failed')}: $e');
    }
  }
}
