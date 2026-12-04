import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/api_error.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../widgets/crew_form.dart';

/// The crew member chooses their own password (tr_crew_set_password):
/// right after signing in with the office's starting password or an OTP
/// (the router brings them here), or from Settings. The current password is
/// asked for only when the server needs it: not after an OTP sign-in, and not
/// when it was just typed on the sign-in screen.
class SetPasswordScreen extends ConsumerStatefulWidget {
  final bool fromSettings;
  const SetPasswordScreen({super.key, this.fromSettings = false});

  @override
  ConsumerState<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends ConsumerState<SetPasswordScreen> {
  final _current = TextEditingController(), _new = TextEditingController(), _again = TextEditingController();
  String? _currentError, _newError, _againError, _message;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  bool get _askCurrent {
    final auth = ref.read(authControllerProvider);
    final s = auth.session;
    if (s == null || s.via == 'OTP' || s.me['has_password'] == false) return false;
    return widget.fromSettings || ref.read(authControllerProvider.notifier).lastPassword == null;
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final ask = _askCurrent;
    setState(() {
      _currentError = ask && _current.text.isEmpty ? l.passwordRequired : null;
      _newError = _new.text.length < 6 ? l.passwordRule : null;
      _againError = _newError == null && _again.text != _new.text ? l.passwordsDiffer : null;
      _message = null;
    });
    if (_currentError != null || _newError != null || _againError != null) return;
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.notifier).setPassword(oldPassword: ask ? _current.text : null, newPassword: _new.text);
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.passwordSaved)));
      if (widget.fromSettings) context.pop();
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = e.code == ApiError.offline ? l.noInternet : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ask = _askCurrent;
    return AuthFrame(
      title: widget.fromSettings ? l.changePassword : l.setPasswordTitle,
      subtitle: l.setPasswordWhy,
      leading: widget.fromSettings ? BackButton(onPressed: () => context.pop()) : null,
      children: [
        if (ask) ...[
          PasswordField(
            fieldKey: const ValueKey('current-password'),
            controller: _current,
            label: l.currentPassword,
            errorText: _currentError,
            enabled: !_busy,
            action: TextInputAction.next,
          ),
          const SizedBox(height: 16),
        ],
        PasswordField(
          fieldKey: const ValueKey('new-password'),
          controller: _new,
          label: l.newPassword,
          helperText: l.passwordRule,
          errorText: _newError,
          enabled: !_busy,
          action: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        PasswordField(
          fieldKey: const ValueKey('again-password'),
          controller: _again,
          label: l.confirmPassword,
          errorText: _againError,
          enabled: !_busy,
          onSubmitted: (_) => _save(),
        ),
        if (_message != null) FormMessage(_message!),
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('save-password'), label: l.savePassword, busy: _busy, onPressed: _save),
        if (!widget.fromSettings)
          TextButton(
            onPressed: _busy ? null : () => ref.read(authControllerProvider.notifier).signOut(),
            child: Text(l.signOut),
          ),
      ],
    );
  }
}
