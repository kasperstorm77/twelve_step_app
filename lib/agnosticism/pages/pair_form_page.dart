import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/barrier_power_pair.dart';
import '../services/agnosticism_service.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/app_fields.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/utils/app_theme.dart';

class PairFormPage extends StatefulWidget {
  final Box<BarrierPowerPair> box;
  final BarrierPowerPair? editingPair;

  const PairFormPage({super.key, required this.box, this.editingPair});

  @override
  State<PairFormPage> createState() => _PairFormPageState();
}

class _PairFormPageState extends State<PairFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _barrierController = TextEditingController();
  final _fearController = TextEditingController();
  final _powerController = TextEditingController();
  final _service = AgnosticismService();

  bool get isEditing => widget.editingPair != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _barrierController.text = widget.editingPair!.barrier;
      _fearController.text = widget.editingPair!.connectedFear;
      _powerController.text = widget.editingPair!.power;
    }
  }

  @override
  void dispose() {
    _barrierController.dispose();
    _fearController.dispose();
    _powerController.dispose();
    super.dispose();
  }

  Future<void> _savePair() async {
    if (!_formKey.currentState!.validate()) return;

    final barrier = _barrierController.text.trim();
    final connectedFear = _fearController.text.trim();
    final power = _powerController.text.trim();

    // A restore behind this page can take the pair away, or fill the paper. What
    // was written is kept either way.
    var archived = false;
    final editing = widget.editingPair;
    if (editing != null && widget.box.containsKey(editing.id)) {
      await _service.updatePair(
        widget.box,
        editing.id,
        barrier,
        power,
        connectedFear: connectedFear,
      );
    } else {
      final pair = await _service.addPair(
        widget.box,
        barrier,
        power,
        connectedFear: connectedFear,
      );
      archived = pair.isArchived;
    }

    if (!mounted) return;
    Navigator.pop(context);
    if (archived) _sayArchived();
  }

  void _sayArchived() => showNotice(
    ScaffoldMessenger.of(context),
    (context) => t(context, 'agnosticism_pair_archived'),
  );

  Future<void> _archivePair() async {
    if (!isEditing) return;

    final confirmed = await askToConfirm(
      context,
      title: t(context, 'agnosticism_archive_title'),
      content: Text(t(context, 'agnosticism_archive_confirm')),
      action: t(context, 'agnosticism_archive'),
    );

    if (confirmed == true) {
      await _service.archivePair(widget.box, widget.editingPair!.id);
      if (!mounted) return;
      Navigator.pop(context);
      _sayArchived();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? t(context, 'agnosticism_edit_pair')
              : t(context, 'agnosticism_add_pair'),
        ),
      ),
      // Android 15 forces edge-to-edge; the body insets past the
      // gesture/navigation bar, the AppBar handles the top.
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: pagePadding(context, top: 12),
            children: [
              ..._field(
                name: 'agnosticism_barrier',
                controller: _barrierController,
                icon: Icons.block,
                color: colorScheme.error,
              ),
              ..._field(
                name: 'agnosticism_fear',
                controller: _fearController,
                icon: Icons.warning_amber_outlined,
                color: colorScheme.tertiary,
              ),
              ..._field(
                name: 'agnosticism_power',
                controller: _powerController,
                icon: Icons.bolt,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 8),

              // Save button
              FilledButton.icon(
                onPressed: _savePair,
                icon: Icon(isEditing ? Icons.save : Icons.add),
                label: Text(
                  isEditing
                      ? t(context, 'agnosticism_update')
                      : t(context, 'agnosticism_add'),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),

              // Archive button (only when editing)
              if (isEditing) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _archivePair,
                  icon: const Icon(Icons.archive),
                  label: Text(t(context, 'agnosticism_archive')),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// One of the three texts, with its icon beside its name.
  List<Widget> _field({
    required String name,
    required TextEditingController controller,
    required IconData icon,
    required Color color,
  }) => [
    Row(
      spacing: 8,
      children: [
        Icon(icon, size: 20, color: color),
        Expanded(child: FieldLabel(t(context, name), color: color)),
      ],
    ),
    const SizedBox(height: 8),
    AppTextField(
      controller: controller,
      hint: t(context, '${name}_hint'),
      minLines: 2,
      maxLines: 5,
      validator: (value) => value == null || value.trim().isEmpty
          ? t(context, '${name}_required')
          : null,
    ),
    const SizedBox(height: 24),
  ];
}
