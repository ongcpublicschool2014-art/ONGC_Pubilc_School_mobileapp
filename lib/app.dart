import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/routes.dart';
import 'config/theme.dart';
import 'l10n/app_localizations.dart';
import 'presentation/providers/auth_controller.dart';
import 'presentation/providers/language_provider.dart';
import 'presentation/providers/sync_providers.dart';
import 'presentation/providers/tracking_providers.dart';
import 'presentation/widgets/maintenance_gate.dart';

/// FIT Transport Crew. Starts the sync coordinator; when the app comes back
/// to the front it sends what waits and refreshes the trips, and asks for the
/// PIN again after more than 2 minutes away.
class CrewApp extends ConsumerStatefulWidget {
  final bool withMaintenanceGate;
  const CrewApp({super.key, this.withMaintenanceGate = true});

  @override
  ConsumerState<CrewApp> createState() => _CrewAppState();
}

class _CrewAppState extends ConsumerState<CrewApp> {
  late final AppLifecycleListener _life;
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    ref.read(syncCoordinatorProvider).start();
    // the driver's phone follows the bus while a trip of a MOBILE_GPS bus runs (phase 5)
    ref.read(trackingProvider);
    _life = AppLifecycleListener(
      onHide: () => _hiddenAt = DateTime.now(),
      onShow: () async {
        final away = _hiddenAt == null ? Duration.zero : DateTime.now().difference(_hiddenAt!);
        _hiddenAt = null;
        final auth = ref.read(authControllerProvider.notifier);
        if (away > const Duration(minutes: 2)) await auth.lock();
        if (ref.read(authControllerProvider).status == AuthStatus.signedIn) {
          await ref.read(syncCoordinatorProvider).kick(force: true);
          // the trips and records again: what the office decided shows as notifications
          await ref.read(syncCoordinatorProvider).lookForNews();
        }
      },
    );
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      routerConfig: router,
      // English or Tamil, as chosen in Settings; else the phone's (English when it is neither)
      locale: ref.watch(languageProvider),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        // As the parent app: system font size is honoured up to 1.3x, so a
        // time or a count never breaks its line.
        final mq = MediaQuery.of(context);
        final body = MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.3)),
          child: child ?? const SizedBox.shrink(),
        );
        return widget.withMaintenanceGate ? MaintenanceGate(child: body) : body;
      },
    );
  }
}
