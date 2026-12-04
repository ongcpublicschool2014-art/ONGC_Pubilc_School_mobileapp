import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pinput/pinput.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../providers/core_providers.dart';
import '../../widgets/crew_form.dart';

/// Reopening the app with the app lock on: the 4-digit PIN, or the
/// fingerprint when the crew member switched that on. A forgotten PIN means
/// signing out (and signing in again with the password or an OTP).
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pin = TextEditingController();
  bool _bio = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _offerFingerprint();
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _offerFingerprint() async {
    final lock = ref.read(appLockProvider);
    final on = await lock.biometricOn && await lock.biometricAvailable();
    if (!mounted) return;
    setState(() => _bio = on);
    if (on) _fingerprint();
  }

  Future<void> _fingerprint() async {
    final ok = await ref.read(appLockProvider).authenticateBiometric(AppLocalizations.of(context).lockFingerprintReason);
    if (ok && mounted) ref.read(authControllerProvider.notifier).unlock();
  }

  Future<void> _check(String pin) async {
    if (await ref.read(appLockProvider).checkPin(pin)) {
      ref.read(authControllerProvider.notifier).unlock();
    } else if (mounted) {
      setState(() => _message = AppLocalizations.of(context).lockWrongPin);
      _pin.clear();
    }
  }

  Future<void> _forgot() async {
    await ref.read(appLockProvider).disable();
    await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = ref.watch(authControllerProvider.select((a) => a.session?.name ?? ''));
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
      title: name.isEmpty ? l.appName : name,
      subtitle: l.lockTitle,
      children: [
        Center(
          child: Pinput(
            key: const ValueKey('lock-pin'),
            length: 4,
            controller: _pin,
            obscureText: true,
            autofocus: !_bio,
            defaultPinTheme: box,
            focusedPinTheme: box.copyDecorationWith(border: Border.all(color: AppColors.primary, width: 2)),
            onCompleted: _check,
          ),
        ),
        if (_message != null) FormMessage(_message!),
        if (_bio) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(onPressed: _fingerprint, icon: const Icon(Icons.fingerprint), label: Text(l.lockUseFingerprint)),
        ],
        const SizedBox(height: 16),
        TextButton(onPressed: _forgot, child: Text(l.lockForgot)),
      ],
    );
  }
}
