import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/utils/api_error.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../widgets/crew_form.dart';

/// Sign in with an SMS OTP (Edge Function crew-otp, then tr_crew_login_otp):
/// the way in before the office has set a password, or after a forgotten
/// or locked one. One OTP per 25 seconds, 5 an hour, valid 5 minutes.
class OtpScreen extends ConsumerStatefulWidget {
  final String mobile;
  const OtpScreen({super.key, this.mobile = ''});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  late final _mobile = TextEditingController(text: widget.mobile);
  final _otp = TextEditingController();
  bool _sent = false, _busy = false;
  int _wait = 0;
  String? _mobileError, _message;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _mobile.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _countDown(int seconds) {
    _timer?.cancel();
    setState(() => _wait = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait = _wait > 0 ? _wait - 1 : 0);
      if (_wait == 0) t.cancel();
    });
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    if (_mobile.text.length != 10) {
      setState(() => _mobileError = l.mobileInvalid);
      return;
    }
    setState(() {
      _mobileError = null;
      _message = null;
      _busy = true;
    });
    try {
      final r = await ref.read(authControllerProvider.notifier).requestOtp(_mobile.text);
      if (!mounted) return;
      final wait = (r['wait_seconds'] as num?)?.toInt() ?? 25;
      setState(() {
        _busy = false;
        switch (r['status']) {
          case 'SENT':
            _sent = true;
            _otp.clear();
            _countDown(25);
          case 'WAIT':
            _message = l.otpWait(wait);
            if (_sent) _countDown(wait);
          case 'NOT_FOUND':
            _message = l.otpNotFound;
          case 'LIMIT':
            _message = l.otpLimit;
          case 'NOT_SET':
            _message = l.otpNotSet;
          default:
            _message = l.otpFailed;
        }
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = e.code == ApiError.offline ? l.noInternet : e.message;
      });
    }
  }

  Future<void> _verify(String code) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final problem = await ref.read(authControllerProvider.notifier).signInWithOtp(_mobile.text, code);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = problem?.message;
        if (problem != null) _otp.clear();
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
    final box = PinTheme(
      width: 48,
      height: AppUi.tap,
      textStyle: AppFonts.body(size: 24, weight: FontWeight.w700),
      decoration: BoxDecoration(
        color: AppColors.fieldBg,
        border: Border.all(color: AppColors.fieldBorder),
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
    );
    return AuthFrame(
      title: l.otpTitle,
      subtitle: l.otpWhy,
      leading: BackButton(onPressed: () => context.pop()),
      children: [
        MobileField(
          controller: _mobile,
          label: l.mobileLabel,
          hint: l.mobileHint,
          errorText: _mobileError,
          enabled: !_busy && !_sent,
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 16),
        if (!_sent)
          BigButton(buttonKey: const ValueKey('send-otp'), label: l.sendOtp, busy: _busy, onPressed: _send)
        else ...[
          Text(l.otpSentTo('+91 ${_mobile.text}'), style: AppFonts.body(size: 15, color: AppColors.ink2)),
          const SizedBox(height: 12),
          Pinput(
            key: const ValueKey('otp'),
            length: 6,
            controller: _otp,
            autofocus: true,
            enabled: !_busy,
            defaultPinTheme: box,
            focusedPinTheme: box.copyDecorationWith(border: Border.all(color: AppColors.primary, width: 2)),
            onCompleted: _verify,
          ),
          const SizedBox(height: 16),
          BigButton(
            buttonKey: const ValueKey('verify-otp'),
            label: l.verify,
            busy: _busy,
            onPressed: () => _otp.text.length == 6 ? _verify(_otp.text) : null,
          ),
          TextButton(
            key: const ValueKey('resend-otp'),
            onPressed: _busy || _wait > 0 ? null : _send,
            child: Text(_wait > 0 ? l.resendIn(_wait) : l.resend),
          ),
        ],
        if (_message != null) FormMessage(_message!),
        TextButton(onPressed: () => context.pop(), child: Text(l.signInWithPassword)),
      ],
    );
  }
}
