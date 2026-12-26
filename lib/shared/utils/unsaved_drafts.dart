/// Text a person typed but did not save, kept while its page is closed.
///
/// A page is thrown away when the person switches tool, when the morning
/// window opens another tool, and after a restore. It takes its draft back in
/// `initState` and hands it over in `deactivate`: after a restore the new page
/// opens before the old one is disposed. Nothing here outlives the app.
class UnsavedDrafts {
  UnsavedDrafts._();

  static final _drafts = <String, Object>{};
  static int _generation = 0;

  /// Read in `initState` and given back to [keep], so a page that closes
  /// because of "Clear all" does not bring its text back.
  static int get generation => _generation;

  /// Hands over the [draft] of [tool], or null when nothing is unsaved. A page
  /// under another one is taken out for a moment and put back: what it handed
  /// over then is forgotten here once it is saved.
  static void keep(String tool, Object? draft, {required int generation}) {
    if (generation != _generation) return;
    if (draft == null) {
      _drafts.remove(tool);
    } else {
      _drafts[tool] = draft;
    }
  }

  /// The draft of [tool], which is then forgotten here.
  static Object? take(String tool) => _drafts.remove(tool);

  /// For "Clear all".
  static void clear() {
    _generation++;
    _drafts.clear();
  }
}
