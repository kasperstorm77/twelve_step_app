import 'package:flutter/widgets.dart';

import '../localizations.dart';
import '../services/google_drive/drive_auth_errors.dart';

const _noConnection = [
  'socketexception',
  'failed host lookup',
  'clientexception',
  'handshakeexception',
  'timeoutexception',
  'network_error',
];

/// Why Drive could not be reached, in the person's language. [error] is an
/// exception or the text of one; one nobody foresaw is shown as it is.
String driveErrorText(BuildContext context, Object error) {
  final text = error.toString().toLowerCase();
  if (_noConnection.any(text.contains)) {
    return t(context, 'drive_no_connection');
  }
  if (isMissingDriveAccess(text)) return t(context, 'drive_no_access');
  if (text.contains('not authenticated') || isRecoverableAuthError(text)) {
    return t(context, 'drive_sign_in_again');
  }
  return '$error';
}
