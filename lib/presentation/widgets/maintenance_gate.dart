import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_ui.dart';
import '../../core/services/maintenance_service.dart';
import '../../l10n/app_localizations.dart';

/// Covers the app while the office runs maintenance on the live database
/// (checked at start and every 90 seconds), as the parent app does.
class MaintenanceGate extends StatefulWidget {
  final Widget child;
  final Future<String?> Function()? check;
  const MaintenanceGate({super.key, required this.child, this.check});

  @override
  State<MaintenanceGate> createState() => _MaintenanceGateState();
}

class _MaintenanceGateState extends State<MaintenanceGate> {
  String? _message;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 90), (_) => _poll());
  }

  Future<void> _poll() async {
    final m = await (widget.check ?? MaintenanceService.check)();
    if (mounted && m != _message) setState(() => _message = m);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_message == null) return widget.child;
    final l = AppLocalizations.of(context);
    return Material(
      color: AppColors.sideBg,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.build_circle_outlined, size: 64, color: AppColors.gold),
              const SizedBox(height: 16),
              Text(l.maintenance, textAlign: TextAlign.center, style: AppFonts.body(size: 18, weight: FontWeight.w700, color: AppColors.onPrimary)),
              if (_message!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(_message!, textAlign: TextAlign.center, style: AppFonts.body(size: 15, color: AppColors.onPrimaryMuted)),
              ],
              const SizedBox(height: 24),
              OutlinedButton(onPressed: _poll, child: Text(l.tryAgain)),
            ]),
          ),
        ),
      ),
    );
  }
}
