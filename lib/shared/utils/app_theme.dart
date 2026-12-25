import 'package:material_ui/material_ui.dart';

import 'page_transitions.dart';
import 'system_ui.dart';

/// What went well, what needs a look, and what is missed or lost. White on one
/// of them, or one of them on a card, can be read by everyone.
const goodColor = Color(0xFF27692B);
const warnColor = Color(0xFFA84300);
const badColor = Color(0xFFB3261E);

/// The look of an [ElevatedButton] that stands out, in one of the colours above.
ButtonStyle filledWith(Color color) => ElevatedButton.styleFrom(
  backgroundColor: color,
  foregroundColor: Colors.white,
);

/// The distance from the side of the screen to every card, field and button of
/// a page, so that they line up.
const pageEdge = 12.0;

/// The room around what a page scrolls. [below] is what is kept free under the
/// last thing: more on a page with an add button, which would cover it.
EdgeInsets pagePadding(
  BuildContext context, {
  double top = 8,
  double below = 32,
}) => EdgeInsets.fromLTRB(
  pageEdge,
  top,
  pageEdge,
  MediaQuery.paddingOf(context).bottom + below,
);

/// [pagePadding]'s `below` for a page with an add button.
const belowAddButton = 88.0;

/// The look of the whole app. What every page or dialog has in common is said
/// here once, and not on each of them.
ThemeData appTheme(TextTheme textTheme) {
  final theme = ThemeData(
    textTheme: textTheme,
    primarySwatch: Colors.blue,
    pageTransitionsTheme: appPageTransitions,
    dialogTheme: DialogThemeData(
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    ),
  );
  return theme.copyWith(
    appBarTheme: AppBarTheme(
      systemOverlayStyle: appSystemOverlayStyle,
      titleTextStyle: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
    ),
  );
}
