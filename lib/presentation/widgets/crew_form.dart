import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_ui.dart';

/// The page frame of the sign-in screens: the app's name over a card.
class AuthFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? leading;
  const AuthFrame({super.key, required this.title, this.subtitle, required this.children, this.leading});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: leading == null ? null : AppBar(leading: leading),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppUi.pad + 4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Icon(Icons.directions_bus_rounded, size: 52, color: AppColors.primary),
                  const SizedBox(height: 12),
                  Text(title, textAlign: TextAlign.center, style: AppFonts.heading(size: 28)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(subtitle!, textAlign: TextAlign.center, style: AppFonts.body(size: 15, color: AppColors.ink2)),
                  ],
                  const SizedBox(height: 24),
                  ...children,
                ]),
              ),
            ),
          ),
        ),
      );
}

/// The 10-digit mobile number field (+91 shown, digits only).
class MobileField extends StatelessWidget {
  final TextEditingController controller;
  final String label, hint;
  final String? errorText;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;
  const MobileField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.errorText,
    this.enabled = true,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => TextField(
        key: const ValueKey('mobile'),
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
        style: AppFonts.body(size: 20, weight: FontWeight.w700, letterSpacing: 1),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
          prefixText: '+91  ',
          prefixIcon: const Icon(Icons.phone_android),
        ),
        onSubmitted: onSubmitted,
      );
}

/// A password field with a show / hide eye.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? errorText, helperText;
  final bool enabled;
  final Key? fieldKey;
  final TextInputAction action;
  final ValueChanged<String>? onSubmitted;
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.fieldKey,
    this.action = TextInputAction.done,
    this.onSubmitted,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) => TextField(
        key: widget.fieldKey,
        controller: widget.controller,
        enabled: widget.enabled,
        obscureText: !_show,
        textInputAction: widget.action,
        maxLength: 64,
        style: AppFonts.body(size: 18),
        decoration: InputDecoration(
          labelText: widget.label,
          errorText: widget.errorText,
          helperText: widget.helperText,
          counterText: '',
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            tooltip: _show ? 'Hide' : 'Show',
            icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            onPressed: () => setState(() => _show = !_show),
          ),
        ),
        onSubmitted: widget.onSubmitted,
      );
}

/// A message box under a form: a refusal (coral) or a note (gold).
class FormMessage extends StatelessWidget {
  final String text;
  final bool isError;
  const FormMessage(this.text, {super.key, this.isError = true});

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('form-message'),
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isError ? AppColors.coralBg : AppColors.goldSoft,
          borderRadius: BorderRadius.circular(AppUi.controlRadius),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(isError ? Icons.error_outline : Icons.info_outline, color: isError ? AppColors.coralInk : AppColors.goldInk, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppFonts.body(size: 15, color: isError ? AppColors.coralInk : AppColors.goldInk))),
        ]),
      );
}

/// A full-width main button with a working state.
class BigButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final Key? buttonKey;
  const BigButton({super.key, required this.label, this.onPressed, this.busy = false, this.buttonKey});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: AppUi.tap,
        child: ElevatedButton(
          key: buttonKey,
          onPressed: busy ? null : onPressed,
          child: busy
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary))
              : Text(label),
        ),
      );
}
