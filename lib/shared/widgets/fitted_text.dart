import 'package:material_ui/material_ui.dart';

import 'app_dialogs.dart';

/// A text of one line that gets smaller where it has too little room, instead
/// of being cut: the name of a page, a tab, a field or a button.
class FittedText extends StatelessWidget {
  const FittedText(
    this.text, {
    super.key,
    this.style,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final String text;
  final TextStyle? style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(text, style: style, maxLines: 1),
  );
}

/// A text of as many lines as it needs, that gets smaller where its longest
/// word is wider than the page, instead of breaking the word in two. Danish has
/// long words, and a column of the board is narrow. A window that has one needs
/// a width of its own, as [CloseDialog] and [EditDialog] do.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final style = DefaultTextStyle.of(context).style.merge(this.style);
      final painter = TextPainter(
        text: TextSpan(
          text: text.replaceAll(RegExp(r'\s+'), '\n'),
          style: style,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final longestWord = painter.width;
      painter.dispose();
      // A little less, because sizes are rounded
      final part = longestWord <= room.maxWidth
          ? 1.0
          : room.maxWidth / longestWord * 0.98;
      return Text(
        text,
        textAlign: textAlign,
        style: style.copyWith(
          fontSize: (style.fontSize ?? 14) * part,
          letterSpacing: (style.letterSpacing ?? 0) * part,
        ),
      );
    },
  );
}
