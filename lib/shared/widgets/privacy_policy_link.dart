import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../localizations.dart';
import 'notice.dart';
import 'app_buttons.dart';

/// Opens the privacy policy in the browser. The page itself has both
/// languages. Google Play asks for this link inside the app.
class PrivacyPolicyLink extends StatelessWidget {
  const PrivacyPolicyLink({super.key});

  /// The same address as on the store pages, see docs/deployment.md.
  static final Uri address = Uri.parse(
    'https://storm-ish.dk/twelve-steps/privacy.html',
  );

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = t(context, 'open_page_failed');
    var opened = false;
    try {
      opened = await launchUrl(address, mode: LaunchMode.externalApplication);
    } catch (_) {
      // No browser: the person gets the address instead.
    }
    if (!opened && messenger.mounted) {
      showNotice(messenger, (_) => '$failed: $address');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppButton.text(
      label: t(context, 'privacy_policy'),
      icon: Icons.open_in_new,
      onPressed: () => _open(context),
    );
  }
}
