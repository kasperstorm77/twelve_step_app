import 'drive_crud_client.dart';

/// The Google account whose Drive holds the backups. Phones sign in through
/// Google's own screen, computers through the browser.
abstract interface class DriveAccount {
  bool get isSignedIn;

  /// Tells one account from another; null where Google does not say.
  String? get id;

  /// What the person sees on the sign-out button; null where unknown.
  String? get name;

  /// Signs in again without asking. False when that is not possible.
  Future<bool> signInSilently();

  /// Asks the person to sign in. False when they cancel; throws when it fails.
  Future<bool> signIn();

  Future<void> signOut();

  /// Gets a new access token after Drive refused the old one.
  Future<bool> renewToken();

  /// Null when there is no access to Drive.
  Future<GoogleDriveCrudClient?> createDriveClient();
}
