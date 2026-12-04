import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/services/location_service.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/core_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/labels.dart';
import '../../widgets/trip_widgets.dart';

/// Cancel a trip not started, or stop (abort) one that has
/// (tr_crew_trip_status): the reason from the school's list and what
/// happened, both. The office sees it on Daily Trips; a breakdown or an
/// accident is also an urgent alert there.
class StatusScreen extends ConsumerStatefulWidget {
  final int tripId;
  final TripStatus to; // cancelled or aborted
  const StatusScreen({super.key, required this.tripId, required this.to});

  @override
  ConsumerState<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends ConsumerState<StatusScreen> {
  TripStatusReasonCode? _reason;
  final _remarks = TextEditingController();
  String? _reasonError, _remarksError;
  bool _busy = false;

  bool get _stop => widget.to == TripStatus.aborted;

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final trip = ref.read(tripProvider(widget.tripId));
    if (trip == null || _busy) return;
    setState(() {
      _reasonError = _reason == null ? l.chooseReason : null;
      _remarksError = _remarks.text.trim().length < 3 ? l.writeWhatHappened : null;
    });
    if (_reasonError != null || _remarksError != null) return;
    setState(() => _busy = true);
    GeoPoint? at;
    try {
      at = await ref.read(locatorProvider)().timeout(const Duration(seconds: 4));
    } catch (_) {}
    await ref.read(tripActionsProvider).changeStatus(trip,
        to: widget.to,
        reason: _reason!,
        remarks: _remarks.text,
        at: at,
        label: _stop ? l.labelStop(TripActions.tripName(trip)) : l.labelCancel(TripActions.tripName(trip)));
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_stop ? l.tripStopped : l.tripCancelled)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(widget.tripId));
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(_stop ? l.stopTitle : l.cancelTitle)),
      body: trip == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
              Text('${trip.scheduleName.isEmpty ? trip.scheduleCode : trip.scheduleName} · ${trip.vehicleCode}', style: AppFonts.heading(size: 20)),
              const SizedBox(height: 8),
              FormMessage(_stop ? l.stopWhy : l.cancelWhy, isError: _stop),
              SectionTitle(l.reasonLabel),
              ChoiceWrap<TripStatusReasonCode>(
                keyPrefix: 'reason',
                values: TripStatusReasonCode.values,
                selected: _reason,
                label: l.reason,
                onSelected: (r) => setState(() {
                  _reason = r;
                  _reasonError = null;
                }),
              ),
              FieldError(_reasonError),
              SectionTitle(l.whatHappened),
              TextField(
                key: const ValueKey('status-remarks'),
                controller: _remarks,
                maxLength: 500,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(hintText: l.whatHappened, errorText: _remarksError, counterText: ''),
                onChanged: (_) => _remarksError == null ? null : setState(() => _remarksError = null),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: AppUi.tap,
                child: ElevatedButton(
                  key: const ValueKey('confirm-status'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral, foregroundColor: Colors.white),
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Text(_stop ? l.stopTrip : l.cancelTrip),
                ),
              ),
            ]),
    );
  }
}
