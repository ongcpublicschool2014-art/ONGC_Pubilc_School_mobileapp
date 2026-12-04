import 'dart:convert';
import 'dart:io';

import 'package:fit_transport_crew/core/constants/app_ui.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/l10n/app_localizations.dart';
import 'package:fit_transport_crew/presentation/providers/language_provider.dart';
import 'package:fit_transport_crew/presentation/screens/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// English and Tamil (master prompt: localisation, phase 5): every text has
/// its Tamil, with the same {fields}; Settings switches the language, and the
/// phone keeps the choice (signing out does not change it).
void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  Map<String, dynamic> arb(String lang) => jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

  test('every English text has its Tamil, with the same fields', () {
    final en = arb('en'), ta = arb('ta');
    final keys = en.keys.where((k) => !k.startsWith('@')).toSet();
    expect(ta.keys.where((k) => !k.startsWith('@')).toSet(), keys);
    final field = RegExp(r'\{(\w+)[,}]');
    for (final k in keys) {
      final want = field.allMatches(en[k] as String).map((m) => m[1]).toSet();
      final got = field.allMatches(ta[k] as String).map((m) => m[1]).toSet();
      expect(got, want, reason: k);
    }
    expect(AppLocalizations.supportedLocales.map((l) => l.languageCode), containsAll(['en', 'ta']));
  });

  testWidgets('Settings: Tamil chosen, the app speaks Tamil, and stays so when it opens again', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(412, 1400);
    addTearDown(t.view.reset);
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final db = memoryDb();
    addTearDown(db.close);

    Widget app() => ProviderScope(
          overrides: testOverrides(api: FakeCrewApi(), keys: keys, db: db),
          // as CrewApp: the chosen language, else the phone's
          child: Consumer(
            builder: (_, ref, _) => MaterialApp(
              locale: ref.watch(languageProvider),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const SettingsScreen(),
            ),
          ),
        );

    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('lang-ta')));
    await t.pumpAndSettle();
    expect(find.text('மொழி'), findsOneWidget);
    expect(find.text('அமைப்புகள்'), findsOneWidget);
    expect(find.text('வெளியேறு'), findsOneWidget);
    expect(keys.data['language'], 'ta');

    await disposeApp(t);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.text('மொழி'), findsOneWidget, reason: 'kept on the phone');
    await t.tap(find.byKey(const ValueKey('lang-en')));
    await t.pumpAndSettle();
    expect(find.text('Sign out'), findsOneWidget);
    await disposeApp(t);
  });
}
