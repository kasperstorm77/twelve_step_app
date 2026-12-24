# Google sign-in and Drive errors

- **Scopes must match.** Play Services answers `signInSilently()` with nothing when the scopes differ from those of the interactive sign-in. Every sign-in asks for `drive.appdata`, on Android also for `email`. iOS always gives the address but never lists `email` as granted, so `requestScopes` would show Google's page every time.
- **The box for Drive is not ticked** on an account's first sign-in, and the sign-in counts without it. Drive then answers 403 `insufficient_scope`, and Android may refuse the token with `failed_to_recover_auth` or `user_recoverable_auth`. `requestScopes` right after `signIn` asks only when the access is missing.
- **A dead token has two shapes.** The Drive client throws `DetailedApiRequestError` with 401 or "Invalid Credentials". `googleapis_auth` throws `AccessDeniedException` whose text is the raw header: `Access was denied (www-authenticate header was: Bearer realm="https://accounts.google.com/", error="invalid_token")`. It contains none of the first one's words.
- **Only sign-in errors are retried.** Treating a 500 or a lost network as one would hide the real fault. The list is in [`drive_auth_errors.dart`](../../lib/shared/services/google_drive/drive_auth_errors.dart), with the real texts in [`drive_auth_error_test.dart`](../../test/drive_auth_error_test.dart).
- **Text above U+00FF** sent as `String.codeUnits` is refused by the upload. Danish letters pass, a long dash or an emoji does not. `utf8.encode` handles all of it.

Sources: [google_sign_in](https://pub.dev/packages/google_sign_in), [googleapis_auth](https://pub.dev/packages/googleapis_auth), errors read from a phone.
