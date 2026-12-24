import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/drive/v3.dart' show DetailedApiRequestError;
import 'package:googleapis_auth/googleapis_auth.dart'
    show AccessDeniedException;
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_auth_errors.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_config.dart';
import 'package:twelvestepsapp/shared/services/google_drive/mobile_google_auth_service.dart';
import 'package:twelvestepsapp/shared/widgets/drive_error_text.dart';

/// On an account's first sign-in, Google's last page has a box for Drive that
/// is not ticked. Somebody who goes on without it is signed in, and Drive
/// refuses every call.
void main() {
  late _Google google;
  late MobileGoogleAuthService account;

  setUp(() {
    google = _Google();
    account = MobileGoogleAuthService();
  });

  test('asks again for Drive when the box was not ticked', () async {
    google.ticksWhenAsked = true;
    expect(await account.signIn(), isTrue);
    expect(google.asked, [
      [driveScope],
    ]);
    expect(account.isSignedIn, isTrue);
  });

  test('is not signed in when Drive is still missing', () async {
    await expectLater(account.signIn(), throwsA(isA<NoDriveAccessException>()));
    expect(account.isSignedIn, isFalse);
    expect(google.signedIn, isFalse, reason: 'the next try starts over');
  });

  test('the app coming back while Google asks does not sign in', () async {
    late bool silently;
    google.whileAsking = () async => silently = await account.signInSilently();
    await expectLater(account.signIn(), throwsA(isA<NoDriveAccessException>()));
    expect(silently, isFalse);
    expect(account.isSignedIn, isFalse);
  });

  test('starts over when Google gives no token', () async {
    google
      ..ticksWhenAsked = true
      ..tokenError = PlatformException(code: 'failed_to_recover_auth');
    await expectLater(account.signIn(), throwsA(isA<PlatformException>()));
    expect(google.signedIn, isFalse);
  });

  test(
    'a lost connection does not make the phone forget the account',
    () async {
      google
        ..ticksWhenAsked = true
        ..tokenError = PlatformException(code: 'network_error');
      await expectLater(account.signIn(), throwsA(isA<PlatformException>()));
      expect(google.signedIn, isTrue);
    },
  );

  test('asks nothing when the person cancels', () async {
    google.cancels = true;
    expect(await account.signIn(), isFalse);
    expect(google.asked, isEmpty);
  });

  testWidgets('says which box is missing', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (inner) {
            context = inner;
            return const SizedBox();
          },
        ),
      ),
    );
    for (final error in <Object>[
      const NoDriveAccessException(),
      // How Android says no to the token.
      PlatformException(code: 'failed_to_recover_auth'),
      PlatformException(code: 'user_recoverable_auth'),
      // Signed in without it by an earlier version.
      AccessDeniedException(
        'Access was denied (www-authenticate header was: Bearer '
        'realm="https://accounts.google.com/", error="insufficient_scope", '
        'scope="$driveScope").',
      ),
      DetailedApiRequestError(
        403,
        'Request had insufficient authentication scopes.',
      ),
    ]) {
      expect(
        driveErrorText(context, error),
        allOf(contains('tick'), contains('Sign out')),
        reason: '$error',
      );
    }
    expect(
      driveErrorText(
        context,
        AccessDeniedException('Access was denied (error="invalid_token").'),
      ),
      'Please sign in with Google again',
    );
  });
}

/// Google's sign-in on a phone.
class _Google {
  _Google() {
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/google_sign_in'),
          _answer,
        );
  }

  bool cancels = false;
  bool ticksWhenAsked = false;
  bool signedIn = false;
  PlatformException? tokenError;
  Future<void> Function()? whileAsking;
  final asked = <List<Object?>>[];

  Future<Object?> _answer(MethodCall call) async {
    switch (call.method) {
      case 'signIn':
        if (cancels) return null;
        signedIn = true;
        return {'email': 'someone@example.com', 'id': '1'};
      case 'signInSilently':
        return {'email': 'someone@example.com', 'id': '1'};
      case 'getTokens':
        if (tokenError case final error?) throw error;
        return {'accessToken': 'token'};
      case 'requestScopes':
        asked.add((call.arguments as Map)['scopes'] as List);
        await whileAsking?.call();
        return ticksWhenAsked;
      case 'signOut':
        signedIn = false;
    }
    return null;
  }
}
