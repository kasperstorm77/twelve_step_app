import 'package:material_ui/material_ui.dart';

import 'fitted_text.dart';

/// The small heading above a value, a field or a part of a card. The one
/// component for it.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.color});

  final String text;

  /// The primary colour when null.
  final Color? color;

  @override
  Widget build(BuildContext context) => WholeWordsText(
    text,
    style: TextStyle(
      color: color ?? Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.w600,
    ),
  );
}

/// The heading above a list or a part of a page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.textAlign});

  final String text;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => WholeWordsText(
    text,
    textAlign: textAlign,
    style: Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
  );
}

/// What the person wrote, under its [FieldLabel]. Without a text only the label
/// is shown.
class LabelledText extends StatelessWidget {
  const LabelledText({
    super.key,
    required this.label,
    required this.text,
    this.color,
    this.maxLines,
  });

  final String label;
  final String? text;

  /// The colour of the label.
  final Color? color;

  /// How much of [text] is shown; all of it when null.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final text = this.text ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(label, color: color),
        if (text.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}
