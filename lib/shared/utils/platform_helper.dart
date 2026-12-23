import 'dart:io' show Platform;

/// Which kind of device the app runs on. There is no web build.
abstract final class PlatformHelper {
  static bool get isMobile => Platform.isAndroid || Platform.isIOS;

  static bool get isDesktop =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;
}
