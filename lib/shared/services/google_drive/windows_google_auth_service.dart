import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'desktop_oauth_config.dart';
import 'drive_account.dart';
import 'drive_config.dart';
import 'drive_crud_client.dart';

/// Google sign-in on Windows, macOS and Linux.
///
/// Google sends the person back to a small server on this computer, the only
/// way it allows for desktop apps. The credentials are kept in Hive.
class WindowsGoogleAuthService implements DriveAccount {
  // OAuth credentials from desktop_oauth_config.dart
  static const String _clientId = desktopOAuthClientId;
  static const String _clientSecret = desktopOAuthClientSecret;

  final Box _credentialsBox;

  auth.AccessCredentials? _credentials;
  HttpServer? _redirectServer;

  static const String _credentialsKey = 'windows_google_credentials';

  WindowsGoogleAuthService(this._credentialsBox);

  /// An expired token is renewed when it is needed.
  @override
  bool get isSignedIn => _credentials != null;

  // The only scope is the app's own folder, so Google does not say who it is.
  @override
  String? get id => null;
  @override
  String? get name => null;

  /// Takes the credentials that were kept, if any.
  @override
  Future<bool> signInSilently() async {
    try {
      final cached = _credentialsBox.get(_credentialsKey);
      if (cached != null) _credentials = _deserializeCredentials(cached);
    } catch (e) {
      if (kDebugMode) print('Silent sign-in failed: $e');
      _credentials = null;
    }
    return isSignedIn;
  }

  /// Interactive sign-in with automatic OAuth flow using loopback HTTP server
  /// Google requires desktop apps to use loopback IP (127.0.0.1) redirect
  @override
  Future<bool> signIn() async {
    try {
      // Start local HTTP server on loopback address
      _redirectServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final port = _redirectServer!.port;
      final redirectUri = 'http://127.0.0.1:$port';

      if (kDebugMode) print('OAuth callback server started on $redirectUri');

      // Create completer to wait for the OAuth callback
      final authCompleter = Completer<String?>();

      // Build OAuth URL with loopback redirect
      final authUrl = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': _clientId,
        'redirect_uri': redirectUri,
        'response_type': 'code',
        'scope': driveScope,
        'access_type': 'offline',
        'prompt': 'consent', // Force consent to get refresh token
      });

      // Listen for the OAuth callback
      _redirectServer!.listen((request) async {
        final uri = request.uri;

        if (kDebugMode) print('Received callback: ${uri.path}?${uri.query}');

        // Get authorization code from query params
        final code = uri.queryParameters['code'];
        final error = uri.queryParameters['error'];

        // Ignore requests without code or error (favicon, etc.)
        if (code == null && error == null) {
          // Send empty response for non-OAuth requests
          request.response
            ..statusCode = HttpStatus.ok
            ..close();
          return;
        }

        // Send response to browser
        if (code != null) {
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.html
            ..write(_getSuccessHtml())
            ..close();

          if (!authCompleter.isCompleted) {
            authCompleter.complete(code);
          }
        } else {
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.html
            ..write(_getErrorHtml(error ?? 'Unknown error'))
            ..close();

          if (!authCompleter.isCompleted) {
            authCompleter.complete(null);
          }
        }
      });

      // Open browser for user to authenticate
      if (await canLaunchUrl(authUrl)) {
        await launchUrl(authUrl, mode: LaunchMode.externalApplication);
      } else {
        await _stopRedirectServer();
        throw Exception('Could not launch browser');
      }

      // Wait for OAuth callback with timeout
      final code = await authCompleter.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => null,
      );

      // Stop the redirect server
      await _stopRedirectServer();

      if (code == null) {
        return false; // Timeout or user cancelled
      }

      // Exchange code for tokens
      final success = await _exchangeCodeForTokens(code, redirectUri);
      if (success) {
        await _cacheCredentials();
        return true;
      }

      return false;
    } catch (e) {
      if (kDebugMode) print('Interactive sign-in failed: $e');
      await _stopRedirectServer();
      return false;
    }
  }

  /// Stop the redirect server if running
  Future<void> _stopRedirectServer() async {
    await _redirectServer?.close(force: true);
    _redirectServer = null;
  }

  /// HTML response for successful authentication
  String _getSuccessHtml() {
    return '''
<!DOCTYPE html>
<html>
<head>
  <title>Sign-in Successful</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; 
           display: flex; justify-content: center; align-items: center; 
           height: 100vh; margin: 0; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); }
    .container { text-align: center; background: white; padding: 40px 60px; 
                 border-radius: 16px; box-shadow: 0 10px 40px rgba(0,0,0,0.2); }
    h1 { color: #22c55e; margin-bottom: 10px; }
    p { color: #666; }
  </style>
</head>
<body>
  <div class="container">
    <h1>✓ Sign-in Successful!</h1>
    <p>You can close this window and return to the app.</p>
  </div>
</body>
</html>
''';
  }

  /// HTML response for failed authentication
  String _getErrorHtml(String error) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <title>Sign-in Failed</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; 
           display: flex; justify-content: center; align-items: center; 
           height: 100vh; margin: 0; background: linear-gradient(135deg, #ef4444 0%, #dc2626 100%); }
    .container { text-align: center; background: white; padding: 40px 60px; 
                 border-radius: 16px; box-shadow: 0 10px 40px rgba(0,0,0,0.2); }
    h1 { color: #ef4444; margin-bottom: 10px; }
    p { color: #666; }
    code { background: #f3f4f6; padding: 4px 8px; border-radius: 4px; }
  </style>
</head>
<body>
  <div class="container">
    <h1>✗ Sign-in Failed</h1>
    <p>Error: <code>$error</code></p>
    <p>Please close this window and try again.</p>
  </div>
</body>
</html>
''';
  }

  /// Sign out and clear cached credentials
  @override
  Future<void> signOut() async {
    _credentials = null;
    await _credentialsBox.delete(_credentialsKey);
    await _stopRedirectServer();
    if (kDebugMode) print('Windows OAuth: Signed out');
  }

  @override
  Future<GoogleDriveCrudClient?> createDriveClient() async {
    if (!isSignedIn) return null;
    if (_isTokenExpired() && !await renewToken()) return null;
    return GoogleDriveCrudClient(accessToken: _credentials!.accessToken.data);
  }

  /// Exchange authorization code for tokens
  Future<bool> _exchangeCodeForTokens(String code, String redirectUri) async {
    try {
      final response = await http.post(
        Uri.parse('https://oauth2.googleapis.com/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'code': code,
          'client_id': _clientId,
          'client_secret': _clientSecret,
          'redirect_uri': redirectUri,
          'grant_type': 'authorization_code',
        },
      );

      if (response.statusCode != 200) {
        if (kDebugMode) {
          print(
            'Token exchange failed: ${response.statusCode} ${response.body}',
          );
        }
        return false;
      }

      final tokens = json.decode(response.body) as Map<String, dynamic>;

      _credentials = auth.AccessCredentials(
        auth.AccessToken(
          'Bearer',
          tokens['access_token'] as String,
          DateTime.now().toUtc().add(
            Duration(seconds: tokens['expires_in'] as int? ?? 3600),
          ),
        ),
        tokens['refresh_token'] as String?,
        [driveScope],
      );

      return true;
    } catch (e) {
      if (kDebugMode) print('Token exchange error: $e');
      return false;
    }
  }

  /// Refresh the access token using refresh token
  @override
  Future<bool> renewToken() async {
    if (_credentials?.refreshToken == null) return false;

    try {
      final response = await http.post(
        Uri.parse('https://oauth2.googleapis.com/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'client_id': _clientId,
          'client_secret': _clientSecret,
          'refresh_token': _credentials!.refreshToken!,
          'grant_type': 'refresh_token',
        },
      );

      if (response.statusCode != 200) {
        if (kDebugMode) {
          print(
            'Token refresh failed: ${response.statusCode} ${response.body}',
          );
        }
        return false;
      }

      final tokens = json.decode(response.body) as Map<String, dynamic>;

      // Update credentials with new access token (keep existing refresh token)
      _credentials = auth.AccessCredentials(
        auth.AccessToken(
          'Bearer',
          tokens['access_token'] as String,
          DateTime.now().toUtc().add(
            Duration(seconds: tokens['expires_in'] as int? ?? 3600),
          ),
        ),
        _credentials!.refreshToken, // Keep existing refresh token
        [driveScope],
      );

      await _cacheCredentials();
      return true;
    } catch (e) {
      if (kDebugMode) print('Token refresh error: $e');
      return false;
    }
  }

  /// Check if access token is expired
  bool _isTokenExpired() {
    if (_credentials?.accessToken == null) return true;

    final expiry = _credentials!.accessToken.expiry;
    final now = DateTime.now().toUtc();

    // Consider expired if less than 5 minutes remaining
    return expiry.difference(now).inMinutes < 5;
  }

  /// Cache credentials securely in Hive
  Future<void> _cacheCredentials() async {
    if (_credentials == null) return;

    final serialized = _serializeCredentials(_credentials!);
    await _credentialsBox.put(_credentialsKey, serialized);
  }

  /// Serialize credentials to Map for storage
  Map<String, dynamic> _serializeCredentials(auth.AccessCredentials creds) {
    return {
      'access_token': creds.accessToken.data,
      'token_type': creds.accessToken.type,
      'expiry': creds.accessToken.expiry.toIso8601String(),
      'refresh_token': creds.refreshToken,
      'scopes': creds.scopes,
    };
  }

  /// Deserialize credentials from storage
  auth.AccessCredentials _deserializeCredentials(Map<dynamic, dynamic> data) {
    return auth.AccessCredentials(
      auth.AccessToken(
        data['token_type'] as String,
        data['access_token'] as String,
        DateTime.parse(data['expiry'] as String),
      ),
      data['refresh_token'] as String?,
      List<String>.from(data['scopes'] as List),
    );
  }
}
