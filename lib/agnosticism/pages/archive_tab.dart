import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/barrier_power_pair.dart';
import '../services/agnosticism_service.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/date_formats.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/row_buttons.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/utils/app_theme.dart';
import '../../shared/widgets/app_buttons.dart';

class ArchiveTab extends StatefulWidget {
  const ArchiveTab({super.key, this.onSwipeToBack});

  final VoidCallback? onSwipeToBack;

  @override
  State<ArchiveTab> createState() => _ArchiveTabState();
}

class _ArchiveTabState extends State<ArchiveTab> {
  final _service = AgnosticismService();
  double _dragDeltaX = 0;

  void _restorePair(
    BuildContext context,
    Box<BarrierPowerPair> box,
    BarrierPowerPair pair,
  ) async {
    final restored = await _service.restorePair(box, pair.id);
    if (!restored || !context.mounted) return;
    showNotice(
      ScaffoldMessenger.of(context),
      (context) => t(context, 'agnosticism_pair_restored'),
    );
  }

  void _deletePair(
    BuildContext context,
    Box<BarrierPowerPair> box,
    BarrierPowerPair pair,
  ) async {
    final confirmed = await askToConfirm(
      context,
      title: t(context, 'agnosticism_delete_title'),
      content: Text(t(context, 'agnosticism_delete_confirm')),
      action: t(context, 'delete'),
      style: ConfirmStyle.delete,
    );

    if (confirmed == true) {
      await _service.deletePair(box, pair.id);
      if (!context.mounted) return;
      showNotice(
        ScaffoldMessenger.of(context),
        (context) => t(context, 'agnosticism_pair_deleted'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final box = Hive.box<BarrierPowerPair>('agnosticism_pairs');

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (details) {
        _dragDeltaX += details.delta.dx;
      },
      onHorizontalDragEnd: (_) {
        const threshold = 40.0;
        final delta = _dragDeltaX;
        _dragDeltaX = 0;
        if (delta.abs() > threshold) {
          widget.onSwipeToBack?.call();
        }
      },
      child: ValueListenableBuilder(
        valueListenable: box.listenable(),
        builder: (context, Box<BarrierPowerPair> box, _) {
          final archivedPairs = _service.getArchivedPairs(box);
          final canRestore = _service.canAddPair(box);

          if (archivedPairs.isEmpty) {
            return EmptyState(
              icon: Icons.archive_outlined,
              text: t(context, 'agnosticism_empty_archive'),
            );
          }

          return ListView.builder(
            padding: pagePadding(context),
            itemCount: archivedPairs.length,
            itemBuilder: (context, index) {
              final pair = archivedPairs[index];
              return _buildArchivedPairCard(context, box, pair, canRestore);
            },
          );
        },
      ),
    );
  }

  Widget _buildArchivedPairCard(
    BuildContext context,
    Box<BarrierPowerPair> box,
    BarrierPowerPair pair,
    bool canRestore,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    // Backups store instants in UTC; convert before showing a calendar date,
    // or a pair archived shortly after local midnight shows the previous day.
    final archivedLocal = pair.archivedAt?.toLocal();
    final archivedDate = archivedLocal != null
        ? formatLongDate(context, archivedLocal)
        : '';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Archived date
          Text(
            '${t(context, 'agnosticism_archived_on')}: $archivedDate',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),

          LabelledText(
            label: t(context, 'agnosticism_barrier'),
            text: pair.barrier,
            color: colorScheme.error,
          ),
          const SizedBox(height: 4),
          // Pairs from before the field existed have no fear.
          if (pair.connectedFear.trim().isNotEmpty) ...[
            LabelledText(
              label: t(context, 'agnosticism_fear'),
              text: pair.connectedFear,
              color: colorScheme.tertiary,
            ),
            const SizedBox(height: 4),
          ],
          LabelledText(
            label: t(context, 'agnosticism_power'),
            text: pair.power,
          ),

          const SizedBox(height: 16),

          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Restore button
              AppButton.text(
                label: t(context, 'agnosticism_restore'),
                icon: Icons.restore,
                onPressed: canRestore
                    ? () => _restorePair(context, box, pair)
                    : null,
              ),
              const SizedBox(width: 8),
              DeleteButton(onPressed: () => _deletePair(context, box, pair)),
            ],
          ),
        ],
      ),
    );
  }
}
