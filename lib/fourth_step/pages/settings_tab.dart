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
    final theme = Theme.of(context);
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

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _exportCsv(context),
                      icon: const Icon(Icons.download, size: 18),
                      label: Text(t(context, 'export_csv')),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t(context, 'fourth_step_compact_view'),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t(context, 'fourth_step_compact_view_desc'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: compactViewEnabled,
                            onChanged: (value) async {
                              await AppSettingsService.setFourthStepCompactViewEnabled(
                                value,
                              );
                              if (mounted) setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _addIAm(box),
                      icon: const Icon(Icons.add),
                      label: Text(t(context, 'add_i_am')),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      t(context, 'i_am_definitions'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const Divider(),
                Expanded(
                  child: definitions.isEmpty
                      ? Center(
                          child: Text(
                            t(context, 'no_entries'),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: definitions.length,
                          itemBuilder: (context, index) {
                            final definition = definitions[index];
                            final theme = Theme.of(context);
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            t(context, 'i_am_name'),
                                            style: TextStyle(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            definition.name,
                                            style: theme.textTheme.bodyMedium,
                                          ),
                                          if (definition.reasonToExist !=
                                                  null &&
                                              definition
                                                  .reasonToExist!
                                                  .isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    t(
                                                      context,
                                                      'reason_to_exist_optional',
                                                    ),
                                                    style: TextStyle(
                                                      color: theme
                                                          .colorScheme
                                                          .primary,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  Text(
                                                    definition.reasonToExist!,
                                                    style: theme
                                                        .textTheme
                                                        .bodyMedium,
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () =>
                                          _editIAm(box, definition),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => _confirmDelete(
                                        context,
                                        box,
                                        definition,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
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

  void _confirmDelete(
    BuildContext context,
    Box<IAmDefinition> box,
    IAmDefinition definition,
  ) {
    final usageCount = _iAmService.getUsageCount(widget.box, definition.id);

    if (usageCount > 0) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t(context, 'delete_i_am')),
          content: Text(
            t(context, 'cannot_delete_i_am_in_use')
                .replaceAll('%name%', definition.name)
                .replaceAll('%count%', usageCount.toString()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t(context, 'close')),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t(context, 'delete_i_am')),
        content: Text(t(context, 'confirm_delete_i_am')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t(context, 'cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final navigator = Navigator.of(context)..pop();
              // A restore behind the question may have brought entries with it.
              if (_iAmService.getUsageCount(widget.box, definition.id) == 0) {
                _iAmService.deleteDefinition(box, definition.id);
              } else {
                _confirmDelete(navigator.context, box, definition);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(t(context, 'delete_i_am')),
          ),
        ],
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
        messenger.showSnackBar(
          SnackBar(content: Text(t(context, 'no_entries'))),
        );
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
        messenger.showSnackBar(
          SnackBar(content: Text('${t(context, 'csv_saved')}: $savedPath')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${t(context, 'export_failed')}: $e')),
      );
    }
  }
}
