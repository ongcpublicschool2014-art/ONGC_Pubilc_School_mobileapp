import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/services/sync_engine.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/local/app_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/sync_providers.dart';

/// Everything entered on the phone and its state: waiting (with no signal it
/// goes when the signal comes back), not accepted (the server's reason, with
/// Send again / Remove) or sent.
class WaitingScreen extends ConsumerWidget {
  const WaitingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final items = ref.watch(outboxItemsProvider).valueOrNull ?? const <OutboxData>[];
    final engine = ref.read(syncEngineProvider);
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.waitingTitle)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        SizedBox(
          height: AppUi.tap,
          child: ElevatedButton.icon(
            key: const ValueKey('send-now'),
            onPressed: () => ref.read(syncCoordinatorProvider).kick(force: true),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(l.sendNow),
          ),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Text(l.nothingWaiting, textAlign: TextAlign.center, style: AppFonts.body(size: 16, color: AppColors.ink2)),
          ),
        for (final o in items)
          Card(
            key: ValueKey('outbox-${o.seq}'),
            margin: const EdgeInsets.only(bottom: AppUi.gap),
            child: Padding(
              padding: const EdgeInsets.all(AppUi.pad),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(
                    switch (o.state) {
                      SyncEngine.synced => Icons.cloud_done_outlined,
                      SyncEngine.failed => Icons.error_outline,
                      _ => Icons.schedule,
                    },
                    color: switch (o.state) {
                      SyncEngine.synced => AppColors.primary,
                      SyncEngine.failed => AppColors.coral,
                      _ => AppColors.goldDark,
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(o.label, style: AppFonts.body(size: 16, weight: FontWeight.w700))),
                  Text(fmtTime(o.createdAt), style: AppFonts.body(size: 13, color: AppColors.ink3)),
                ]),
                if (o.state == SyncEngine.failed && o.lastError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(l.refused(o.lastError!), style: AppFonts.body(size: 14, color: AppColors.coralInk)),
                  ),
                if (o.state == SyncEngine.pending && o.lastError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(o.lastError!, style: AppFonts.body(size: 14, color: AppColors.ink3)),
                  ),
                if (o.state != SyncEngine.synced)
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => engine.discard(o.seq), child: Text(l.discard)),
                    TextButton(
                      onPressed: () async {
                        await engine.retry(o.seq);
                        await ref.read(syncCoordinatorProvider).kick(force: true);
                      },
                      child: Text(l.retry),
                    ),
                  ]),
              ]),
            ),
          ),
      ]),
    );
  }
}
