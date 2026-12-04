import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/core_providers.dart';
import '../../widgets/crew_form.dart';

/// Switches the app lock on: a 4-digit PIN, typed twice.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  final _pin = TextEditingController();
  String? _first, _message;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _done(String pin) async {
    final l = AppLocalizations.of(context);
    if (_first == null) {
      setState(() {
        _first = pin;
        _message = null;
      });
      _pin.clear();
      return;
    }
    if (pin != _first) {
      setState(() {
        _first = null;
        _message = l.pinsDiffer;
      });
      _pin.clear();
      return;
    }
    await ref.read(appLockProvider).setPin(pin);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final box = PinTheme(
      width: 56,
      height: AppUi.tap + 4,
      textStyle: AppFonts.body(size: 26, weight: FontWeight.w700),
      decoration: BoxDecoration(
        color: AppColors.fieldBg,
        border: Border.all(color: AppColors.fieldBorder),
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
    );
    return AuthFrame(
      title: l.appLock,
      subtitle: _first == null ? l.setPin : l.confirmPin,
      leading: BackButton(onPressed: () => context.pop()),
      children: [
        Center(
          child: Pinput(
            key: ValueKey('pin-${_first == null ? 1 : 2}'),
            length: 4,
            controller: _pin,
            obscureText: true,
            autofocus: true,
            defaultPinTheme: box,
            onCompleted: _done,
          ),
        ),
        if (_message != null) FormMessage(_message!),
      ],
    );
  }
}
