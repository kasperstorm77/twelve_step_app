import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../fourth_step/models/inventory_entry.dart';
import '../../fourth_step/models/i_am_definition.dart';
import '../../fourth_step/services/i_am_service.dart';
import '../../shared/localizations.dart';
import 'i_am_dialog.dart';
import 'inventory_category_texts.dart';

class FormTab extends StatefulWidget {
  final TextEditingController resentmentController;
  final TextEditingController reasonController;
  final TextEditingController affectController;
  final TextEditingController partController;
  final TextEditingController defectController;
  final bool isEditing; // Whether we're editing an existing entry
  final List<String> selectedIAmIds; // Multiple I Am IDs
  final InventoryCategory selectedCategory;
  final ValueChanged<List<String>>?
  onIAmIdsChanged; // Callback for multiple I Ams
  final ValueChanged<InventoryCategory>? onCategoryChanged;
  final VoidCallback? onSave;
  final VoidCallback? onCancel;

  const FormTab({
    super.key,
    required this.resentmentController,
    required this.reasonController,
    required this.affectController,
    required this.partController,
    required this.defectController,
    this.isEditing = false,
    this.selectedIAmIds = const [],
    this.selectedCategory = InventoryCategory.resentment,
    this.onIAmIdsChanged,
    this.onCategoryChanged,
    this.onSave,
    this.onCancel,
  });

  @override
  State<FormTab> createState() => _FormTabState();
}

class _FormTabState extends State<FormTab> {
  List<TextEditingController> get _controllers => [
    widget.resentmentController,
    widget.reasonController,
    widget.affectController,
    widget.partController,
    widget.defectController,
  ];

  /// An entry without a word and without an "I Am" says nothing.
  bool get _isEmpty =>
      widget.selectedIAmIds.isEmpty &&
      _controllers.every((controller) => controller.text.trim().isEmpty);

  @override
  Widget build(BuildContext context) {
    final iAmBox = Hive.box<IAmDefinition>('i_am_definitions');
    final iAmService = IAmService();
    // Get all selected I Am definitions
    final selectedIAms = widget.selectedIAmIds
        .map((id) => iAmService.findById(iAmBox, id))
        .where((def) => def != null)
        .cast<IAmDefinition>()
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Category selector
            _buildCategorySelector(context),
            const SizedBox(height: 16),

            // Field 1: Resentment / Fear / Who did I hurt
            _buildTextField(
              context,
              widget.resentmentController,
              widget.selectedCategory.field1Key,
            ),

            // I Am selections + Field 2 (Reason/Cause/What did I do)
            _buildIAmWithReasonField(
              context,
              iAmBox,
              selectedIAms,
              widget.reasonController,
              widget.selectedCategory.field2Key,
            ),

            // Field 3: Affects my (with category-specific tooltip)
            _buildTextField(
              context,
              widget.affectController,
              'affects_my',
              tooltipKey: widget.selectedCategory.affectsTooltipKey,
            ),

            // Field 4: My part (same for all categories)
            _buildTextField(
              context,
              widget.partController,
              'my_part',
              tooltipKey: 'part_tooltip',
            ),

            // Field 5: Shortcoming(s) (same for all categories)
            _buildTextField(
              context,
              widget.defectController,
              'shortcoming_field',
            ),

            const SizedBox(height: 20),
            ListenableBuilder(
              listenable: Listenable.merge(_controllers),
              builder: (context, _) => ElevatedButton.icon(
                icon: Icon(widget.isEditing ? Icons.save : Icons.add),
                onPressed: _isEmpty ? null : widget.onSave,
                label: Text(
                  widget.isEditing
                      ? t(context, 'save_changes')
                      : t(context, 'add_entry'),
                ),
              ),
            ),
            if (widget.isEditing && widget.onCancel != null)
              TextButton.icon(
                icon: const Icon(Icons.cancel),
                onPressed: widget.onCancel,
                label: Text(t(context, 'cancel_edit')),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySelector(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: DropdownButtonFormField<InventoryCategory>(
          initialValue: widget.selectedCategory,
          decoration: InputDecoration(
            labelText: t(context, 'category'),
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          items: InventoryCategory.values.map((category) {
            return DropdownMenuItem<InventoryCategory>(
              value: category,
              child: Row(
                children: [
                  Icon(
                    category.icon,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Text(t(context, category.nameKey)),
                ],
              ),
            );
          }).toList(),
          onChanged: (category) {
            if (category != null) {
              widget.onCategoryChanged?.call(category);
            }
          },
        ),
      ),
    );
  }

  Widget _buildIAmWithReasonField(
    BuildContext context,
    Box<IAmDefinition> iAmBox,
    List<IAmDefinition> selectedIAms,
    TextEditingController reasonController,
    String labelKey,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Display all selected I Ams above the field (stacked vertically)
          if (selectedIAms.isNotEmpty)
            ...selectedIAms.map((selectedIAm) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.person,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${t(context, 'i_am')}: ',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        selectedIAm.name,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(
                            context,
                          ).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    if (selectedIAm.reasonToExist != null &&
                        selectedIAm.reasonToExist!.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.help_outline, size: 18),
                        tooltip: selectedIAm.reasonToExist,
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(selectedIAm.name),
                              content: Text(selectedIAm.reasonToExist!),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: Text(t(context, 'close')),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: t(context, 'remove_i_am'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        // By id: the list can hold an id whose definition was
                        // deleted, which has no row here.
                        widget.onIAmIdsChanged?.call([
                          for (final id in widget.selectedIAmIds)
                            if (id != selectedIAm.id) id,
                        ]);
                      },
                    ),
                  ],
                ),
              );
            }),

          // Reason field with person icon to add more I Ams
          TextField(
            controller: reasonController,
            minLines: 1,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              labelText: t(context, labelKey),
              border: const OutlineInputBorder(),
              alignLabelWithHint: true,
              prefixIcon: IconButton(
                icon: Icon(
                  selectedIAms.isEmpty
                      ? Icons.person_add_outlined
                      : Icons.person_add,
                  color: selectedIAms.isEmpty
                      ? Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.6)
                      : Theme.of(context).colorScheme.primary,
                ),
                tooltip: t(context, 'select_i_am'),
                onPressed: () => _showIAmSelection(context, iAmBox),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showIAmSelection(BuildContext context, Box<IAmDefinition> iAmBox) {
    final definitions = iAmBox.values.toList();
    String searchQuery = '';

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) {
          final filteredDefinitions = definitions.where((def) {
            if (searchQuery.isEmpty) return true;
            return def.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
                (def.reasonToExist?.toLowerCase().contains(
                      searchQuery.toLowerCase(),
                    ) ??
                    false);
          }).toList();

          return AlertDialog(
            title: Text(t(context, 'select_i_am')),
            content: SizedBox(
              width: double.maxFinite,
              height: MediaQuery.of(context).size.height * 0.6,
              child: Column(
                children: [
                  // Search field
                  TextField(
                    decoration: InputDecoration(
                      labelText: t(context, 'search'),
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        searchQuery = value;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  // List of I Am definitions
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount:
                          filteredDefinitions.length +
                          1, // +1 for "Add new" option
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          // "Add new I Am" option
                          return Card(
                            color: Theme.of(
                              context,
                            ).colorScheme.secondaryContainer,
                            child: ListTile(
                              leading: Icon(
                                Icons.add_circle,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              title: Text(
                                t(context, 'add_i_am'),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onTap: () {
                                Navigator.of(dialogContext).pop();
                                _addIAm(iAmBox);
                              },
                            ),
                          );
                        }

                        final definition = filteredDefinitions[index - 1];
                        final isAlreadySelected = widget.selectedIAmIds
                            .contains(definition.id);

                        return Card(
                          color: isAlreadySelected
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          child: ListTile(
                            leading: Icon(
                              isAlreadySelected
                                  ? Icons.check_circle
                                  : Icons.person,
                              color: isAlreadySelected
                                  ? Theme.of(context).colorScheme.primary
                                  : null,
                            ),
                            title: Text(
                              definition.name,
                              style: TextStyle(
                                fontWeight: isAlreadySelected
                                    ? FontWeight.bold
                                    : null,
                              ),
                            ),
                            subtitle:
                                definition.reasonToExist != null &&
                                    definition.reasonToExist!.isNotEmpty
                                ? Text(
                                    definition.reasonToExist!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            trailing: isAlreadySelected
                                ? Text(
                                    t(context, 'already_added'),
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      fontSize: 12,
                                    ),
                                  )
                                : null,
                            onTap: () {
                              if (!isAlreadySelected) {
                                // Add to selection and close dialog
                                final newIds = List<String>.from(
                                  widget.selectedIAmIds,
                                );
                                newIds.add(definition.id);
                                widget.onIAmIdsChanged?.call(newIds);
                              }
                              Navigator.of(dialogContext).pop();
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(t(context, 'close')),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Makes a new "I Am" and chooses it for this entry.
  Future<void> _addIAm(Box<IAmDefinition> iAmBox) async {
    final definition = await showIAmDialog(context);
    if (definition == null) return;
    await IAmService().addDefinition(iAmBox, definition);
    if (!mounted) return;
    widget.onIAmIdsChanged?.call([...widget.selectedIAmIds, definition.id]);
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController controller,
    String key, {
    String? tooltipKey,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        minLines: 1,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        decoration: InputDecoration(
          labelText: t(context, key),
          border: const OutlineInputBorder(),
          alignLabelWithHint: true,
          suffixIcon: tooltipKey != null
              ? GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(t(context, key)),
                        content: Text(t(context, tooltipKey)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(t(context, 'close')),
                          ),
                        ],
                      ),
                    );
                  },
                  child: const Icon(
                    Icons.help_outline,
                    size: 20,
                    color: Colors.grey,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
