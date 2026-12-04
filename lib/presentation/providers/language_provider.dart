import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/key_store.dart';
import '../../l10n/app_localizations.dart';
import 'core_providers.dart';

/// The app's language: English or Tamil (Settings), or the phone's when none
/// is chosen. It belongs to the phone, not the crew member: signing out keeps
/// it (KeyStore 'language').
class LanguageController extends Notifier<Locale?> {
  static const key = 'language';

  @override
  Locale? build() {
    Future.microtask(_load);
    return null;
  }

  Future<void> _load() async {
    final v = await ref.read(keyStoreProvider).read(key);
    if (v != null && _supported(v)) state = Locale(v);
  }

  /// [code] 'en' or 'ta'; null follows the phone.
  Future<void> choose(String? code) async {
    await ref.read(keyStoreProvider).write(key, code);
    state = code == null ? null : Locale(code);
  }
}

final languageProvider = NotifierProvider<LanguageController, Locale?>(LanguageController.new);

bool _supported(String code) => AppLocalizations.supportedLocales.any((l) => l.languageCode == code);

/// The texts in the app's language, away from a screen (the notifications,
/// the GPS notice, the background task): the chosen language, else the
/// phone's when the app has it, else English.
AppLocalizations textsFor(Locale? chosen) {
  if (chosen != null && _supported(chosen.languageCode)) return lookupAppLocalizations(chosen);
  final phone = PlatformDispatcher.instance.locale.languageCode;
  return lookupAppLocalizations(Locale(_supported(phone) ? phone : 'en'));
}

/// [textsFor] with the language kept in [keys] (the background task).
Future<AppLocalizations> textsFromStore(KeyStore keys) async {
  String? v;
  try {
    v = await keys.read(LanguageController.key);
  } catch (_) {}
  return textsFor(v == null ? null : Locale(v));
}
