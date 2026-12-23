import 'package:flutter_modular/flutter_modular.dart';
import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../models/app_entry.dart';
import '../pages/data_management_page.dart';
import '../services/app_help_service.dart';
import '../services/app_switcher_service.dart';
import '../services/locale_provider.dart';

/// The four actions every tool has in its app bar: switch tool, help, Data
/// Management and language.
///
/// [appId] picks the help text. [onDataManagementClosed] redraws the page,
/// because a restore may have replaced what it shows.
List<Widget> appBarActions(
  BuildContext context, {
  required String appId,
  required VoidCallback onDataManagementClosed,
}) => [
  IconButton(
    icon: const Icon(Icons.apps),
    tooltip: t(context, 'switch_app'),
    onPressed: () => _showAppSwitcher(context),
    visualDensity: VisualDensity.compact,
  ),
  IconButton(
    icon: const Icon(Icons.help_outline),
    tooltip: t(context, 'help'),
    onPressed: () => AppHelpService.showHelpDialog(context, appId),
    visualDensity: VisualDensity.compact,
  ),
  IconButton(
    icon: const Icon(Icons.settings),
    tooltip: t(context, 'data_management'),
    onPressed: () async {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const DataManagementPage()),
      );
      if (context.mounted) onDataManagementClosed();
    },
    visualDensity: VisualDensity.compact,
  ),
  PopupMenuButton<String>(
    onSelected: (code) =>
        Modular.get<LocaleProvider>().changeLocale(Locale(code)),
    itemBuilder: (context) => [
      PopupMenuItem(value: 'en', child: Text(t(context, 'lang_english'))),
      PopupMenuItem(value: 'da', child: Text(t(context, 'lang_danish'))),
    ],
    icon: const Icon(Icons.language),
    padding: EdgeInsets.zero,
  ),
];

Future<void> _showAppSwitcher(BuildContext context) {
  final currentAppId = AppSwitcherService.getSelectedAppId();
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      return AlertDialog(
        title: Text(
          t(dialogContext, 'select_app'),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final app in AvailableApps.getAll(dialogContext))
                _AppChoice(
                  name: app.name,
                  isSelected: app.id == currentAppId,
                  onTap: () async {
                    if (app.id != currentAppId) {
                      await AppSwitcherService.setSelectedAppId(app.id);
                    }
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t(dialogContext, 'cancel')),
          ),
        ],
      );
    },
  );
}

class _AppChoice extends StatelessWidget {
  const _AppChoice({
    required this.name,
    required this.isSelected,
    required this.onTap,
  });

  final String name;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isSelected ? theme.colorScheme.primary : null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : null,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
