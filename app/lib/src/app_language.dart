import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The UI language chosen in the File menu, persisted: null follows the
/// device. `main.dart` feeds it to `MaterialApp.locale`, so a change
/// re-resolves the locale (and every string) in the same frame.
class AppLanguage extends ChangeNotifier {
  AppLanguage._(this._prefs, this._locale);

  static const _key = 'locale';

  /// Loads the saved choice (a BCP-47 tag); none, or unreadable storage,
  /// follows the device.
  static Future<AppLanguage> load() async {
    try {
      final prefs = SharedPreferencesAsync();
      final tag = await prefs.getString(_key);
      return AppLanguage._(prefs, tag == null ? null : localeFromTag(tag));
    } catch (_) {
      return AppLanguage._(null, null);
    }
  }

  /// An unsaved choice (tests, or when the host doesn't pass one).
  AppLanguage.memory([Locale? locale]) : this._(null, locale);

  final SharedPreferencesAsync? _prefs;
  Locale? _locale;

  /// The chosen language, or null for the system default.
  Locale? get locale => _locale;
  set locale(Locale? value) {
    if (value == _locale) return;
    _locale = value;
    notifyListeners();
    final prefs = _prefs;
    if (prefs == null) return;
    (value == null
            ? prefs.remove(_key)
            : prefs.setString(_key, value.toLanguageTag()))
        .catchError((_) {});
  }
}

/// Parses a BCP-47 tag such as `de`, `en-GB` or `zh-Hant`.
Locale localeFromTag(String tag) {
  final parts = tag.split(RegExp('[-_]'));
  String? script, country;
  for (final p in parts.skip(1)) {
    if (p.length == 4) {
      script = p;
    } else {
      country = p;
    }
  }
  return Locale.fromSubtags(
    languageCode: parts.first,
    scriptCode: script,
    countryCode: country,
  );
}

/// The name of [locale] in its own language (an autonym), for the
/// language menu.
String languageDisplayName(Locale locale) =>
    _autonyms[locale.toLanguageTag()] ??
    _autonyms[locale.languageCode] ??
    locale.toLanguageTag();

const _autonyms = {
  'en': 'English',
  'en-AU': 'English (Australia)',
  'en-GB': 'English (United Kingdom)',
  'ar': 'العربية',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'hi': 'हिन्दी',
  'id': 'Bahasa Indonesia',
  'it': 'Italiano',
  'ja': '日本語',
  'ko': '한국어',
  'nl': 'Nederlands',
  'pl': 'Polski',
  'pt': 'Português (Brasil)',
  'ru': 'Русский',
  'th': 'ไทย',
  'tr': 'Türkçe',
  'uk': 'Українська',
  'vi': 'Tiếng Việt',
  'zh': '简体中文',
  'zh-Hant': '繁體中文',
};
