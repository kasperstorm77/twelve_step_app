import 'package:material_ui/material_ui.dart';

import '../models/inventory_entry.dart';

/// How a category looks: its icon, and the keys of the texts that differ from
/// category to category. The keys are written out, so a search finds them.
extension InventoryCategoryTexts on InventoryCategory {
  IconData get icon => switch (this) {
    InventoryCategory.resentment => Icons.sentiment_very_dissatisfied,
    InventoryCategory.fear => Icons.warning_amber,
    InventoryCategory.harms => Icons.heart_broken,
    InventoryCategory.sexualHarms => Icons.privacy_tip,
  };

  String get nameKey => switch (this) {
    InventoryCategory.resentment => 'category_resentment',
    InventoryCategory.fear => 'category_fear',
    InventoryCategory.harms => 'category_harms',
    InventoryCategory.sexualHarms => 'category_sexual_harms',
  };

  String get field1Key => switch (this) {
    InventoryCategory.resentment => 'resentment_field1',
    InventoryCategory.fear => 'fear_field1',
    InventoryCategory.harms => 'harms_field1',
    InventoryCategory.sexualHarms => 'sexual_harms_field1',
  };

  String get field2Key => switch (this) {
    InventoryCategory.resentment => 'resentment_field2',
    InventoryCategory.fear => 'fear_field2',
    InventoryCategory.harms => 'harms_field2',
    InventoryCategory.sexualHarms => 'sexual_harms_field2',
  };

  String get affectsTooltipKey => switch (this) {
    InventoryCategory.resentment => 'affects_my_tooltip_resentment',
    InventoryCategory.fear => 'affects_my_tooltip_fear',
    InventoryCategory.harms => 'affects_my_tooltip_harms',
    InventoryCategory.sexualHarms => 'affects_my_tooltip_sexual_harms',
  };

  String get compactField1Key => switch (this) {
    InventoryCategory.resentment => 'compact_prefix_resentment',
    InventoryCategory.fear => 'compact_prefix_fear',
    InventoryCategory.harms => 'compact_prefix_harms',
    InventoryCategory.sexualHarms => 'compact_prefix_sexual_harms',
  };

  String get compactField2Key => switch (this) {
    InventoryCategory.resentment => 'compact_prefix_cause',
    InventoryCategory.fear => 'compact_prefix_why',
    InventoryCategory.harms ||
    InventoryCategory.sexualHarms => 'compact_prefix_what',
  };
}
