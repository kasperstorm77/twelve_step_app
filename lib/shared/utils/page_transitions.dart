import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// How a page moves when another one opens over it.
///
/// `flutter_modular` builds the home page as a route of the Material library
/// inside Flutter, and every page the app opens is a route of `material_ui`.
/// Between two kinds of route the page underneath moves only when the upper
/// one says how, and on Android the default says nothing.
const appPageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: _AndroidPageTransitions(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.windows: ZoomPageTransitionsBuilder(),
    TargetPlatform.linux: ZoomPageTransitionsBuilder(),
  },
);

class _AndroidPageTransitions extends PredictiveBackPageTransitionsBuilder {
  const _AndroidPageTransitions();

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      const FadeForwardsPageTransitionsBuilder().delegatedTransition;
}
