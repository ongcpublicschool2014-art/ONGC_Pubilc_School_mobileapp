import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../l10n/app_localizations.dart';

/// Shown while the phone's saved session is read (a moment).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.sideBg,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.directions_bus_rounded, size: 64, color: AppColors.gold),
            const SizedBox(height: 16),
            Text(AppLocalizations.of(context).appName, style: AppFonts.heading(size: 28, color: AppColors.onPrimary)),
            const SizedBox(height: 24),
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.gold)),
          ]),
        ),
      );
}
