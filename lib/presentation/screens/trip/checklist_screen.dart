import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../data/models/checklist.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/trip_widgets.dart';

/// The pre-trip checklist (tr_crew_checklist_save, PRE_TRIP): every item
/// of the school's list that applies to this trip's way, answered OK, not
/// OK (with what is wrong) or not applicable. A mandatory item not OK stops
/// the start; the office sees it at once. Saved on the phone, sent when
/// there is signal; it can be changed until the trip starts.
class ChecklistScreen extends ConsumerStatefulWidget {
  final int tripId;
  const ChecklistScreen({super.key, required this.tripId});

  @override
  ConsumerState<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends ConsumerState<ChecklistScreen> {
  Map<int, ChecklistAnswer>? _answers;
  bool _showErrors = false;

  void _save() {
    final l = AppLocalizations.of(context);
    final trip = ref.read(tripProvider(widget.tripId));
    if (trip == null) return;
    final items = _items();
    final answers = _answers ?? const <int, ChecklistAnswer>{};
    final incomplete = items.any((i) {
      final a = answers[i.id];
      if (a == null) return i.mandatory;
      if (a.result == TripChecklistResult.fail && a.remarks.trim().isEmpty) return true;
      return i.needsPhoto && a.result != TripChecklistResult.na && a.photoId == null;
    });
    if (incomplete) {
      setState(() => _showErrors = true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.answerMarked)));
      return;
    }
    ref.read(tripActionsProvider).saveChecklist(
          trip,
          ChecklistItemPhase.preTrip,
          [for (final i in items) ?answers[i.id]],
          label: l.labelChecklist(TripActions.tripName(trip)),
        );
    ref.sendSoon();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.checklistSaved)));
    context.pop();
  }

  List<ChecklistItem> _items() {
    final trip = ref.read(tripProvider(widget.tripId));
    return ref
        .read(checklistItemsProvider)
        .where((i) => i.phase == ChecklistItemPhase.preTrip && i.askedOn(trip?.direction))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(widget.tripId));
    ref.watch(checklistItemsProvider);
    final items = _items();
    // the answers so far (the server's, or this phone's not yet sent) to start from
    _answers ??= trip == null ? null : {...trip.answers};
    final answers = _answers ?? const <int, ChecklistAnswer>{};
    final gaps = checklistGaps(items, answers, ChecklistItemPhase.preTrip, trip?.direction);
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.preTripChecklist)),
      body: trip == null
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(l.noChecklist, textAlign: TextAlign.center)))
              : ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
                  Text(l.checklistProgress(items.where((i) => answers.containsKey(i.id)).length, items.length),
                      style: AppFonts.body(size: 15, color: AppColors.ink2, weight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  for (final i in items)
                    ChecklistTile(
                      item: i,
                      answer: answers[i.id],
                      showErrors: _showErrors,
                      onChanged: (a) => setState(() => _answers = {...answers, i.id: a}),
                    ),
                  if (gaps.failed.isNotEmpty)
                    FormMessage(l.checklistBlocks(gaps.failed.map((i) => i.text).join(', ')), key: const ValueKey('checklist-blocks')),
                  const SizedBox(height: 16),
                  BigButton(buttonKey: const ValueKey('save-checklist'), label: l.saveChecklist, onPressed: _save),
                ]),
    );
  }
}
