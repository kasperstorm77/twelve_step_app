/// The app's name on the device and on every screen, in every language.
///
/// This is deliberately **not** a localization key: a window title or a
/// launcher icon that changes with the language looks like a different app.
///
/// Only the stores have a Danish name: `12 Steps App` in English and
/// `12 Trins App` in Danish, with nothing added (ADR-0009).
///
/// Every Dart reference comes from here, and the names in the Android manifest,
/// the iPhone's Info.plist and the Mac's AppInfo.xcconfig match it;
/// `test/naming_rule_test.dart` checks them and the store names.
const appDisplayName = '12 Steps App';
