import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/routes.dart';
import '../../../core/utils/api_error.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../widgets/crew_form.dart';

/// Sign in with the mobile number the transport office has and the password
/// it gave (tr_crew_login). The server's reason is shown when it refuses:
/// wrong password (with tries left), locked for 15 minutes, no password yet
/// (then the OTP sign-in is the way in).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _mobile = TextEditingController();
  final _password = TextEditingController();
  String? _mobileError, _passwordError, _message;
  bool _busy = false;

  @override
  void dispose() {
    _mobile.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _mobileError = _mobile.text.length == 10 ? null : l.mobileInvalid;
      _passwordError = _password.text.isEmpty ? l.passwordRequired : null;
      _message = null;
    });
    if (_mobileError != null || _passwordError != null) return;
    setState(() => _busy = true);
    try {
      final problem = await ref.read(authControllerProvider.notifier).signInWithPassword(_mobile.text, _password.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = problem?.message;
      });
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
    final notice = ref.watch(authControllerProvider.select((a) => a.notice));
    return AuthFrame(
      title: l.appName,
      subtitle: l.loginSubtitle,
      children: [
        if (notice == ApiError.sessionRevoked) FormMessage(l.sessionEnded, isError: false),
        const SizedBox(height: 8),
        MobileField(controller: _mobile, label: l.mobileLabel, hint: l.mobileHint, errorText: _mobileError, enabled: !_busy),
        const SizedBox(height: 16),
        PasswordField(
          fieldKey: const ValueKey('password'),
          controller: _password,
          label: l.passwordLabel,
          errorText: _passwordError,
          enabled: !_busy,
          onSubmitted: (_) => _signIn(),
        ),
        if (_message != null) FormMessage(_message!),
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('sign-in'), label: l.signIn, busy: _busy, onPressed: _signIn),
        const SizedBox(height: 12),
        TextButton.icon(
          key: const ValueKey('use-otp'),
          onPressed: _busy ? null : () => context.push('${Routes.otp}?mobile=${_mobile.text}'),
          icon: const Icon(Icons.sms_outlined),
          label: Text(l.signInWithOtp),
        ),
      ],
    );
  }
}
