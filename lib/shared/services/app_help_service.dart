import 'package:material_ui/material_ui.dart';
import '../localizations.dart';
import '../models/app_entry.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/labelled_text.dart';

/// Service providing context-sensitive help content for each app
class AppHelpService {
  /// Get help content for a specific app
  static AppHelpContent getHelpContent(BuildContext context, String appId) {
    switch (appId) {
      case AvailableApps.fourthStepInventory:
        return AppHelpContent(
          title: t(context, 'help_4th_step_title'),
          sections: [
            HelpSection(
              title: t(context, 'help_4th_step_purpose_title'),
              content: t(context, 'help_4th_step_purpose'),
            ),
            HelpSection(
              title: t(context, 'help_4th_step_fields_title'),
              content: t(context, 'help_4th_step_fields'),
            ),
            HelpSection(
              title: t(context, 'help_4th_step_i_am_title'),
              content: t(context, 'help_4th_step_i_am'),
            ),
          ],
        );

      case AvailableApps.eighthStepAmends:
        return AppHelpContent(
          title: t(context, 'help_8th_step_title'),
          sections: [
            HelpSection(
              title: t(context, 'help_8th_step_purpose_title'),
              content: t(context, 'help_8th_step_purpose'),
            ),
            HelpSection(
              title: t(context, 'help_8th_step_fields_title'),
              content: t(context, 'help_8th_step_fields'),
            ),
            HelpSection(
              title: t(context, 'help_8th_step_using_title'),
              content: t(context, 'help_8th_step_using'),
            ),
          ],
        );

      case AvailableApps.eveningRitual:
        return AppHelpContent(
          title: t(context, 'help_evening_ritual_title'),
          sections: [
            HelpSection(
              title: t(context, 'help_evening_ritual_purpose_title'),
              content: t(context, 'help_evening_ritual_purpose'),
            ),
            HelpSection(
              title: t(context, 'help_evening_ritual_reflection_types_title'),
              content: t(context, 'help_evening_ritual_reflection_types'),
            ),
            HelpSection(
              title: t(context, 'help_evening_ritual_focus_title'),
              content: t(context, 'help_evening_ritual_focus'),
            ),
          ],
        );

      case AvailableApps.gratitude:
        return AppHelpContent(
          title: t(context, 'help_gratitude_title'),
          sections: [
            HelpSection(
              title: t(context, 'help_gratitude_purpose_title'),
              content: t(context, 'help_gratitude_purpose'),
            ),
            HelpSection(
              title: t(context, 'help_gratitude_practice_title'),
              content: t(context, 'help_gratitude_practice'),
            ),
          ],
        );

      case AvailableApps.agnosticism:
        return AppHelpContent(
          title: t(context, 'help_agnosticism_title'),
          sections: [
            HelpSection(
              title: t(context, 'help_agnosticism_purpose_title'),
              content: t(context, 'help_agnosticism_purpose'),
            ),
            HelpSection(
              title: t(context, 'help_agnosticism_barriers_title'),
              content: t(context, 'help_agnosticism_barriers'),
            ),
            HelpSection(
              title: t(context, 'help_agnosticism_powers_title'),
              content: t(context, 'help_agnosticism_powers'),
            ),
            HelpSection(
              title: t(context, 'help_agnosticism_process_title'),
              content: t(context, 'help_agnosticism_process'),
            ),
          ],
        );

      case AvailableApps.morningRitual:
        return AppHelpContent(
          title: t(context, 'help_morning_ritual_title'),
          sections: [
            HelpSection(
              title: t(context, 'help_morning_ritual_purpose_title'),
              content: t(context, 'help_morning_ritual_purpose'),
            ),
            HelpSection(
              title: t(context, 'help_morning_ritual_items_title'),
              content: t(context, 'help_morning_ritual_items'),
            ),
            HelpSection(
              title: t(context, 'help_morning_ritual_practice_title'),
              content: t(context, 'help_morning_ritual_practice'),
            ),
          ],
        );

      case AvailableApps.notifications:
        return AppHelpContent(
          title: t(context, 'help_notifications_title'),
          sections: [
            HelpSection(
              title: t(context, 'help_notifications_purpose_title'),
              content: t(context, 'help_notifications_purpose'),
            ),
            HelpSection(
              title: t(context, 'help_notifications_setup_title'),
              content: t(context, 'help_notifications_setup'),
            ),
            HelpSection(
              title: t(context, 'help_notifications_timing_title'),
              content: t(context, 'help_notifications_timing'),
            ),
          ],
        );

      default:
        return AppHelpContent(
          title: t(context, 'help'),
          sections: [
            HelpSection(
              title: t(context, 'information'),
              content: t(context, 'help_not_available'),
            ),
          ],
        );
    }
  }

  /// Show help dialog for current app
  static void showHelpDialog(BuildContext context, String appId) {
    final helpContent = getHelpContent(context, appId);

    showMessage(
      context,
      title: helpContent.title,
      icon: Icons.help_outline,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final section in helpContent.sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: LabelledText(label: section.title, text: section.content),
            ),
        ],
      ),
    );
  }
}

/// Data class for help content
class AppHelpContent {
  final String title;
  final List<HelpSection> sections;

  AppHelpContent({required this.title, required this.sections});
}

/// Data class for help section
class HelpSection {
  final String title;
  final String content;

  HelpSection({required this.title, required this.content});
}
