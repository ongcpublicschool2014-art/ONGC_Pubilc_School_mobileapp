import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/sync_engine.dart';
import '../../../data/models/trip.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/core_providers.dart';
import '../../providers/sync_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/labels.dart';

/// The red SOS button, on a running trip.
class SosButton extends StatelessWidget {
  final Trip trip;
  const SosButton({super.key, required this.trip});

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
        key: const ValueKey('sos'),
        heroTag: 'sos',
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.sos, size: 28),
        label: Text(AppLocalizations.of(context).sos, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        onPressed: () => showSosSheet(context, trip),
      );
}

Future<void> showSosSheet(BuildContext context, Trip trip) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SosSheet(trip: trip),
    );

/// SOS, breakdown or accident: an urgent event the office sees on Daily
/// Trips (tr_crew_event_save), with where the bus is when the phone knows.
/// It is sent at once when there is signal and kept until there is when
/// not; calling the transport in-charge is always one tap away.
class SosSheet extends ConsumerStatefulWidget {
  final Trip trip;
  const SosSheet({super.key, required this.trip});

  @override
  ConsumerState<SosSheet> createState() => _SosSheetState();
}

class _SosSheetState extends ConsumerState<SosSheet> {
  TripEventType _type = TripEventType.sos;
  final _remarks = TextEditingController();
  bool _busy = false;
  bool? _sent; // null: not yet; true: the office has it; false: kept for signal

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    GeoPoint? at;
    try {
      at = await ref.read(locatorProvider)().timeout(const Duration(seconds: 4));
    } catch (_) {}
    final id = await ref.read(tripActionsProvider).raiseEvent(widget.trip, _type,
        remarks: _remarks.text, at: at, label: l.labelEvent(l.event(_type), TripActions.tripName(widget.trip)));
    await ref.read(syncCoordinatorProvider).kick(force: true);
    final row = await ref.read(syncEngineProvider).byUuid(id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _sent = row?.state == SyncEngine.synced;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tel = ref.watch(crewRulesProvider).inchargeMobile;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppUi.pad, 0, AppUi.pad, AppUi.pad + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(l.sosTitle, style: AppFonts.heading(size: 24, color: AppColors.coralInk)),
          const SizedBox(height: 12),
          if (_sent == null) ...[
            Text(l.sosWhat, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final t in const [TripEventType.sos, TripEventType.breakdown, TripEventType.accident])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  height: AppUi.tap,
                  child: OutlinedButton(
                    key: ValueKey('sos-${t.code}'),
                    onPressed: _busy ? null : () => setState(() => _type = t),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _type == t ? AppColors.coralBg : null,
                      foregroundColor: _type == t ? AppColors.coralInk : AppColors.ink,
                      side: BorderSide(color: _type == t ? AppColors.coral : AppColors.fieldBorder, width: _type == t ? 2 : 1),
                    ),
                    child: Text(l.event(t), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            TextField(
              key: const ValueKey('sos-remarks'),
              controller: _remarks,
              enabled: !_busy,
              maxLength: 300,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(labelText: l.sosDetails, counterText: ''),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: AppUi.tap,
              child: ElevatedButton.icon(
                key: const ValueKey('sos-send'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: Colors.white),
                onPressed: _busy ? null : _send,
                icon: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Icon(Icons.campaign_outlined),
                label: Text(l.sosSend, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ),
          ] else
            FormMessage(_sent! ? l.sosSent : l.sosSaved, key: const ValueKey('sos-result'), isError: !_sent!),
          const SizedBox(height: 12),
          if (tel.isNotEmpty)
            SizedBox(
              height: AppUi.tap,
              child: OutlinedButton.icon(
                key: const ValueKey('sos-call'),
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: tel)),
                icon: const Icon(Icons.call, color: AppColors.primary),
                label: Text('${l.callIncharge} · $tel'),
              ),
            )
          else
            Text(l.noIncharge, style: AppFonts.body(size: 14.5, color: AppColors.ink2)),
        ]),
      ),
    );
  }
}
