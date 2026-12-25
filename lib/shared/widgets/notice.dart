import 'package:material_ui/material_ui.dart';

import '../utils/app_theme.dart';

/// Says for some [seconds] at the bottom of the screen how something went. The
/// one component for it.
///
/// [text] is looked up when it is drawn: what is told about can change the
/// language of the app. The page that asked may be gone by then, so it takes
/// the [messenger] before it waits.
void showNotice(
  ScaffoldMessengerState messenger,
  String Function(BuildContext context) text, {
  int seconds = 4,
  bool isError = false,
}) {
  if (!messenger.mounted) return;
  messenger.showSnackBar(
    SnackBar(
      content: Builder(builder: (context) => Text(text(context))),
      duration: Duration(seconds: seconds),
      backgroundColor: isError ? badColor : null,
    ),
  );
}
