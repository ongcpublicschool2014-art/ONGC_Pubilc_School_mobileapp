import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_ui.dart';
import '../../core/services/update_service.dart';
import '../../l10n/app_localizations.dart';

/// The hosted note of the newest version (tests give one that answers nothing).
final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());

/// Offered once per run of the app (the parent app's rule): someone who
/// says Later is asked again the next time the app starts.
bool _askedThisRun = false;

/// Checks for a newer version and offers it. Quiet when there is none or no
/// signal. [always]: Settings' "Check for updates", which also says when
/// the app is up to date.
Future<void> maybePromptUpdate(BuildContext context, WidgetRef ref, {bool always = false}) async {
  if (_askedThisRun && !always) return;
  final info = await ref.read(updateServiceProvider).check();
  if (!context.mounted) return;
  if (info == null) {
    if (always) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).updateNone)));
    }
    return;
  }
  _askedThisRun = true;
  await showDialog<void>(context: context, barrierDismissible: !info.mandatory, builder: (_) => UpdateDialog(info: info));
}

class UpdateDialog extends StatefulWidget {
  final UpdateInfo info;
  const UpdateDialog({super.key, required this.info});

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _busy = false;
  double _progress = 0;
  String? _error;

  Future<void> _install() async {
    setState(() {
      _busy = true;
      _error = null;
      _progress = 0;
    });
    final err = await downloadAndInstallApk(widget.info, (p) {
      if (mounted) setState(() => _progress = p);
    });
    if (mounted) {
      setState(() {
        _busy = false;
        _error = err == null ? null : '${AppLocalizations.of(context).updateFailed}\n$err';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final i = widget.info;
    // a mandatory update cannot be put off with the back button either
    return PopScope(
      canPop: !i.mandatory && !_busy,
      child: AlertDialog(
        title: Row(children: [
          const Icon(Icons.system_update, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(l.updateTitle, style: AppFonts.body(size: 18, weight: FontWeight.w800))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.updateReady(i.version), style: AppFonts.body(size: 16, weight: FontWeight.w600)),
          if (i.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(i.notes.trim(), style: AppFonts.body(size: 14, color: AppColors.ink2)),
          ],
          if (_busy) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 6),
            Text(l.updateDownloading((_progress * 100).round()), style: AppFonts.body(size: 13, color: AppColors.ink3)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: AppFonts.body(size: 13, color: AppColors.coralInk)),
          ],
        ]),
        actions: _busy
            ? const []
            : [
                if (!i.mandatory) TextButton(key: const ValueKey('update-later'), onPressed: () => Navigator.pop(context), child: Text(l.updateLater)),
                FilledButton.icon(key: const ValueKey('update-now'), onPressed: _install, icon: const Icon(Icons.download), label: Text(l.updateNow)),
              ],
      ),
    );
  }
}
