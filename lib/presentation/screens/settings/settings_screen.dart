import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../config/routes.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../providers/core_providers.dart';
import '../../providers/language_provider.dart';
import '../../providers/sync_providers.dart';
import '../../widgets/update_dialog.dart';

final _lockStateProvider = FutureProvider.autoDispose<({bool on, bool bio, bool bioAvailable})>((ref) async {
  final lock = ref.watch(appLockProvider);
  return (on: await lock.enabled, bio: await lock.biometricOn, bioAvailable: await lock.biometricAvailable());
});

final _versionProvider = FutureProvider<String>((ref) async {
  try {
    final p = await PackageInfo.fromPlatform();
    return '${p.version} (${p.buildNumber})';
  } catch (_) {
    return '-';
  }
});

/// The crew member, the app lock, their password, what waits to be sent,
/// and signing out.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final waiting = ref.read(waitingCountProvider).valueOrNull ?? 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.signOutConfirm),
        content: waiting > 0 ? Text(l.signOutLoses(waiting), style: const TextStyle(color: AppColors.coralInk)) : null,
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          TextButton(key: const ValueKey('confirm-sign-out'), onPressed: () => Navigator.pop(c, true), child: Text(l.signOut)),
        ],
      ),
    );
    if (ok == true) await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(authControllerProvider.select((a) => a.session));
    final lock = ref.watch(_lockStateProvider).valueOrNull;
    final waiting = ref.watch(waitingCountProvider).valueOrNull ?? 0;
    final me = s?.me ?? const {};
    final type = StaffType.fromCode(me['staff_type']);
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppUi.pad),
            child: Row(children: [
              const CircleAvatar(radius: 28, backgroundColor: AppColors.primarySoft, child: Icon(Icons.person, size: 30, color: AppColors.primary)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(asText(me['full_name']), style: AppFonts.body(size: 19, weight: FontWeight.w700)),
                  Text([asText(me['staff_code']), type == null ? '' : type.code[0] + type.code.substring(1).toLowerCase(), asText(me['mobile'])].where((e) => e.isNotEmpty).join(' · '),
                      style: AppFonts.body(size: 14, color: AppColors.ink2)),
                  Text(s?.schoolName ?? '', style: AppFonts.body(size: 14, color: AppColors.ink2)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: AppUi.gap),
        Card(
          child: Column(children: [
            SwitchListTile(
              key: const ValueKey('app-lock'),
              title: Text(l.appLock, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
              subtitle: Text(l.appLockWhy),
              value: lock?.on ?? false,
              onChanged: (on) async {
                if (on) {
                  await context.push(Routes.pin);
                } else {
                  await ref.read(appLockProvider).disable();
                }
                ref.invalidate(_lockStateProvider);
              },
            ),
            if ((lock?.on ?? false) && (lock?.bioAvailable ?? false))
              SwitchListTile(
                key: const ValueKey('fingerprint'),
                title: Text(l.useFingerprint, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
                value: lock?.bio ?? false,
                onChanged: (on) async {
                  await ref.read(appLockProvider).setBiometric(on);
                  ref.invalidate(_lockStateProvider);
                },
              ),
            const Divider(),
            ListTile(
              minTileHeight: AppUi.tap,
              leading: const Icon(Icons.password),
              title: Text(l.changePassword, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.changePassword),
            ),
            const Divider(),
            ListTile(
              key: const ValueKey('waiting-row'),
              minTileHeight: AppUi.tap,
              leading: Icon(Icons.cloud_upload_outlined, color: waiting > 0 ? AppColors.goldDark : null),
              title: Text(l.waitingTitle, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
              subtitle: Text(waiting > 0 ? l.waitingItems(waiting) : l.nothingWaiting),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.waiting),
            ),
          ]),
        ),
        const SizedBox(height: AppUi.gap),
        Card(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(children: [
                const Icon(Icons.translate),
                const SizedBox(width: 16),
                Expanded(child: Text(l.language, style: AppFonts.body(size: 16, weight: FontWeight.w700))),
                SegmentedButton<String>(
                  key: const ValueKey('language'),
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English', key: ValueKey('lang-en'))),
                    ButtonSegment(value: 'ta', label: Text('தமிழ்', key: ValueKey('lang-ta'))),
                  ],
                  selected: {ref.watch(languageProvider)?.languageCode ?? Localizations.localeOf(context).languageCode},
                  onSelectionChanged: (s) => ref.read(languageProvider.notifier).choose(s.first),
                ),
              ]),
            ),
            const Divider(),
            ListTile(
              key: const ValueKey('check-update'),
              minTileHeight: AppUi.tap,
              leading: const Icon(Icons.system_update_outlined),
              title: Text(l.updateCheck, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => maybePromptUpdate(context, ref, always: true),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: AppUi.tap,
          child: OutlinedButton.icon(
            key: const ValueKey('sign-out'),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.coralInk),
            onPressed: () => _signOut(context, ref),
            icon: const Icon(Icons.logout),
            label: Text(l.signOut),
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text(l.version(ref.watch(_versionProvider).valueOrNull ?? ''), style: AppFonts.body(size: 13, color: AppColors.ink3))),
      ]),
    );
  }
}
