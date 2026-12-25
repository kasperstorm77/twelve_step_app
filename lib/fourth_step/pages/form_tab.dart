import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../fourth_step/models/inventory_entry.dart';
import '../../fourth_step/models/i_am_definition.dart';
import '../../fourth_step/services/i_am_service.dart';
import '../../shared/localizations.dart';
import 'i_am_dialog.dart';
import 'inventory_category_texts.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fields.dart';
import '../../shared/utils/app_theme.dart';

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

    return SingleChildScrollView(
      padding: pagePadding(context, top: 16),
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
    );
  }

  Widget _buildCategorySelector(BuildContext context) {
    return ChoiceField(
      label: t(context, 'category'),
      value: widget.selectedCategory,
      choices: [
        for (final category in InventoryCategory.values)
          Choice(category, t(context, category.nameKey), icon: category.icon),
      ],
      onChanged: (category) {
        if (category != null) widget.onCategoryChanged?.call(category);
      },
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
                margin: const EdgeInsets.only(bottom: 12),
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
                          showMessage(
                            context,
                            title: selectedIAm.name,
                            content: Text(selectedIAm.reasonToExist!),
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
          AppTextField(
            controller: reasonController,
            maxLines: null,
            label: t(context, labelKey),
            prefixIcon: IconButton(
              icon: Icon(
                selectedIAms.isEmpty
                    ? Icons.person_add_outlined
                    : Icons.person_add,
                color: Theme.of(context).colorScheme.primary,
              ),
              tooltip: t(context, 'select_i_am'),
              onPressed: () => _showIAmSelection(context, iAmBox),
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

          return CloseDialog(
            title: t(context, 'select_i_am'),
            content: SizedBox(
              width: double.maxFinite,
              height: MediaQuery.of(context).size.height * 0.6,
              child: Column(
                children: [
                  // Search field
                  AppTextField(
                    label: t(context, 'search'),
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    onChanged: (value) => setState(() => searchQuery = value),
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
                          return AppCard(
                            color: Theme.of(
                              context,
                            ).colorScheme.secondaryContainer,
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              _addIAm(iAmBox);
                            },
                            child: Row(
                              spacing: 12,
                              children: [
                                Icon(
                                  Icons.add_circle,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                Expanded(
                                  child: FieldLabel(t(context, 'add_i_am')),
                                ),
                              ],
                            ),
                          );
                        }

                        final definition = filteredDefinitions[index - 1];
                        final isAlreadySelected = widget.selectedIAmIds
                            .contains(definition.id);

                        final colors = Theme.of(context).colorScheme;
                        final reason = definition.reasonToExist ?? '';
                        return AppCard(
                          color: isAlreadySelected
                              ? colors.primaryContainer
                              : null,
                          onTap: () {
                            if (!isAlreadySelected) {
                              widget.onIAmIdsChanged?.call([
                                ...widget.selectedIAmIds,
                                definition.id,
                              ]);
                            }
                            Navigator.of(dialogContext).pop();
                          },
                          child: Row(
                            spacing: 12,
                            children: [
                              Icon(
                                isAlreadySelected
                                    ? Icons.check_circle
                                    : Icons.person,
                                color: isAlreadySelected
                                    ? colors.primary
                                    : null,
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      definition.name,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyLarge,
                                    ),
                                    if (reason.isNotEmpty)
                                      Text(
                                        reason,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    if (isAlreadySelected)
                                      FieldLabel(t(context, 'already_added')),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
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
      child: AppTextField(
        controller: controller,
        maxLines: null,
        label: t(context, key),
        help: tooltipKey == null ? null : t(context, tooltipKey),
      ),
    );
  }
}
