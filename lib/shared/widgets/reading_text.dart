import 'package:material_ui/material_ui.dart';

/// A text to read: a prayer or a reading. The one component for it.
///
/// It is read from the left. Centred, the lines of a longer text start in a new
/// place each time.
class ReadingText extends StatelessWidget {
  /// In full, on its own ground.
  const ReadingText(this.text, {super.key}) : _isNote = false;

  /// Small, as a line under something else.
  const ReadingText.note(this.text, {super.key}) : _isNote = true;

  final String text;
  final bool _isNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = _isNote
        ? theme.textTheme.bodySmall
        : theme.textTheme.bodyLarge;
    final body = Text(
      joinWrappedLines(text),
      style: style?.copyWith(fontStyle: FontStyle.italic, height: 1.5),
      textAlign: TextAlign.start,
    );
    if (_isNote) return body;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: body,
    );
  }
}

final _startsSmall = RegExp(r'^\p{Ll}', unicode: true);
final _startsWithLetter = RegExp(r'^\p{L}', unicode: true);
final _listMarker = RegExp(r'^(\p{L}|\d+)[.)]\s', unicode: true);
final _endsSentence = RegExp(r'[.!?:]["”’»)]?$');

/// [text] without the line breaks that came along when it was pasted from a
/// narrow column. On a phone they break the lines a second time.
///
/// A line that goes on with a small letter belongs to the one before. When most
/// lines of a paragraph do, one with a capital does too, unless a sentence ended
/// before it. Paragraphs, verses with a capital on each line, lists with a marker
/// and what follows a colon stay as they are. Only for the screen: the stored
/// text is the person's own.
String joinWrappedLines(String text) {
  final paragraphs = <List<String>>[[]];
  for (final line in text.trim().split(RegExp(r'\r\n|\r|\n'))) {
    if (line.trim().isNotEmpty) {
      paragraphs.last.add(line.trim());
    } else if (paragraphs.last.isNotEmpty) {
      paragraphs.add([]);
    }
  }
  return paragraphs.map(_joinParagraph).join('\n\n');
}

String _joinParagraph(List<String> lines) {
  if (lines.isEmpty) return '';
  bool goesOn(int i) =>
      _startsSmall.hasMatch(lines[i]) &&
      !_listMarker.hasMatch(lines[i]) &&
      !lines[i - 1].endsWith(':');

  final breaks = [for (var i = 1; i < lines.length; i++) i];
  final isWrapped = breaks.where(goesOn).length * 2 > breaks.length;
  final joined = StringBuffer(lines.first);
  for (final i in breaks) {
    final belongs =
        goesOn(i) ||
        isWrapped &&
            _startsWithLetter.hasMatch(lines[i]) &&
            !_listMarker.hasMatch(lines[i]) &&
            !_endsSentence.hasMatch(lines[i - 1]);
    joined.write('${belongs ? ' ' : '\n'}${lines[i]}');
  }
  return joined.toString();
}
