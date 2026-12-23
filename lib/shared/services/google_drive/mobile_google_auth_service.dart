import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'drive_account.dart';
import 'drive_config.dart';
import 'drive_crud_client.dart';

/// Google sign-in on Android and iOS.
///
/// The app has this one instance. Two of them once disagreed about who was
/// signed in, and backups went on with the token of the account before.
class MobileGoogleAuthService implements DriveAccount {
  // iOS needs the server's client id for access to Drive; Android does not.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', driveScope],
    serverClientId: Platform.isIOS
        ? '628217349107-2u1kqe686mqd9a2mncfs4hr9sgmq4f9k.apps.googleusercontent.com'
        : null,
  );

  GoogleSignInAccount? _user;
  String? _accessToken;

  @override
  bool get isSignedIn => _user != null && _accessToken != null;

  @override
  String? get id => _user?.id;

  @override
  String? get name => _user?.displayName ?? _user?.email;

  @override
  Future<bool> signInSilently() async {
    try {
      return await _use(await _googleSignIn.signInSilently());
    } catch (e) {
      if (kDebugMode) print('Silent sign-in failed: $e');
      return false;
    }
  }

  @override
  Future<bool> signIn() async => _use(await _googleSignIn.signIn());

  @override
  Future<void> signOut() async {
    _user = null;
    _accessToken = null;
    await _googleSignIn.signOut();
  }

  Future<bool> _use(GoogleSignInAccount? account) async {
    if (account == null) return false;
    final token = (await account.authentication).accessToken;
    if (token == null) throw StateError('Google gave no access token');
    _user = account;
    _accessToken = token;
    return true;
  }

  /// The old token is dropped first: Android otherwise hands out the same one
  /// that Drive just refused.
  @override
  Future<bool> renewToken() async {
    try {
      final account = _user ?? await _googleSignIn.signInSilently();
      try {
        await account?.clearAuthCache();
      } catch (_) {}
      return await _use(account);
    } catch (e) {
      if (kDebugMode) print('Token renewal failed: $e');
      return false;
    }
  }

  @override
  Future<GoogleDriveCrudClient?> createDriveClient() async =>
      isSignedIn ? GoogleDriveCrudClient(accessToken: _accessToken!) : null;
}
