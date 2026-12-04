import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/routes.dart';
import '../../l10n/app_localizations.dart';
import 'update_dialog.dart';

/// The three tabs (as the parent app's MainScaffold): Trips, My work (leave,
/// fuel, service, alternate vehicle, the month) and Settings. Once the
/// signed-in app shows, a newer version is offered (once per run).
class MainScaffold extends ConsumerStatefulWidget {
  final String location;
  final Widget child;
  const MainScaffold({super.key, required this.location, required this.child});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  static const _tabs = [Routes.trips, Routes.records, Routes.settings];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybePromptUpdate(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final location = widget.location;
    final index = location.startsWith(Routes.settings) ? 2 : (location.startsWith(Routes.records) ? 1 : 0);
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(_tabs[i]),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.directions_bus_outlined), selectedIcon: const Icon(Icons.directions_bus), label: l.navTrips),
          NavigationDestination(
            key: const ValueKey('nav-records'),
            icon: const Icon(Icons.assignment_outlined),
            selectedIcon: const Icon(Icons.assignment),
            label: l.navRecords,
          ),
          NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: l.navSettings),
        ],
      ),
    );
  }
}
