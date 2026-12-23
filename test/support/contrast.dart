import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// How much two colours differ, from 1 (the same) to 21 (black on white).
double contrast(Color a, Color b) {
  final light = a.computeLuminance(), dark = b.computeLuminance();
  return light > dark
      ? (light + 0.05) / (dark + 0.05)
      : (dark + 0.05) / (light + 0.05);
}

/// Fails when the button's text cannot be told from its background. The limit
/// is the one for bold text and controls in the web's accessibility rules.
void expectReadable(ButtonStyleButton button, {Color page = Colors.white}) {
  final text = button.style?.foregroundColor?.resolve({});
  expect(text, isNotNull, reason: 'the button names its text colour');
  final background = button.style?.backgroundColor?.resolve({}) ?? page;
  expect(contrast(text!, background), greaterThanOrEqualTo(3));
}
