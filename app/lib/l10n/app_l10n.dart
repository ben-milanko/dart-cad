import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';
import 'app_localizations_en.dart';

/// Resolves the app's localizations for [context], falling back to English
/// when no [AppLocalizations.delegate] is registered - so widgets work out
/// of the box (and widget tests that pump bare screens keep finding English
/// text) without every test having to register delegates.
AppLocalizations appL10n(BuildContext context) =>
    Localizations.of<AppLocalizations>(context, AppLocalizations) ??
    AppLocalizationsEn();

/// Every delegate the app registers.
///
/// Written out instead of spreading gen-l10n's
/// `AppLocalizations.localizationsDelegates`: that generated list carries
/// the legacy `flutter_localizations` delegates, while this is a
/// material_ui app, whose Material, Cupertino and widgets strings come
/// from material_ui's [GlobalMaterialLocalizations.delegates].
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  DartCadViewerLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// The locales the app ships, English first: with no matching platform
/// locale (Linux's C locale, say) Flutter falls back to the first entry.
final List<Locale> appSupportedLocales = [
  const Locale('en'),
  for (final l in AppLocalizations.supportedLocales)
    if (l != const Locale('en')) l,
];
