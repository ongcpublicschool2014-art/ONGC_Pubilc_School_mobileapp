import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_ui.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/records.dart';
import '../../l10n/app_localizations.dart';
import '../providers/records_providers.dart';
import '../providers/sync_providers.dart';
import '../providers/trip_providers.dart';
import 'labels.dart';

/// A day, as a big button that opens the calendar.
class DateField extends StatelessWidget {
  final String label;
  final DateTime value;
  final DateTime first, last;
  final ValueChanged<DateTime> onChanged;
  final Key? buttonKey;
  const DateField({super.key, required this.label, required this.value, required this.first, required this.last, required this.onChanged, this.buttonKey});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppFonts.body(size: 14, weight: FontWeight.w600, color: AppColors.ink2)),
        const SizedBox(height: 4),
        SizedBox(
          height: AppUi.tap,
          width: double.infinity,
          child: OutlinedButton.icon(
            key: buttonKey,
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: value, firstDate: first, lastDate: last);
              if (d != null) onChanged(d);
            },
            icon: const Icon(Icons.event_outlined),
            label: Align(alignment: Alignment.centerLeft, child: Text(fmtDate(value), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          ),
        ),
      ]);
}

/// What the office decided, as a tag ([code]: the server's status).
class StatusTag extends StatelessWidget {
  final String text;
  final String? code;
  const StatusTag(this.text, this.code, {super.key});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = decisionColors(code);
    return Tag(text, fg: fg, bg: bg);
  }
}

/// A record kept on the phone and not sent yet.
class WaitingIcon extends StatelessWidget {
  const WaitingIcon({super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: AppLocalizations.of(context).waitingToSend,
        child: const Icon(Icons.cloud_upload_outlined, size: 18, color: AppColors.goldDark),
      );
}

/// "No signal: as of 9:10 AM." over the lists when the server's copy could
/// not be fetched now.
class AsOfNote extends ConsumerWidget {
  const AsOfNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final snap = ref.watch(recordsControllerProvider).valueOrNull;
    if (snap == null || snap.error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(snap.fetchedAt == null ? l.recordsNever : l.recordsAsOf(fmtDateTime(snap.fetchedAt)),
          key: const ValueKey('records-offline'), style: AppFonts.body(size: 14, color: AppColors.ink2, weight: FontWeight.w600)),
    );
  }
}

/// Writes the server refused ([kinds], or all): the reason, and Remove or
/// Send again.
class RecordProblems extends ConsumerWidget {
  final Set<String>? kinds;
  const RecordProblems({super.key, this.kinds});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(crewRequestsProvider).valueOrNull?.problems ?? const <RecordProblem>[];
    final list = [for (final p in all) if (kinds == null || kinds!.contains(p.kind)) p];
    if (list.isEmpty) return const SizedBox.shrink();
    final engine = ref.read(syncEngineProvider);
    return Column(children: [
      for (final p in list)
        Container(
          key: ValueKey('record-problem-${p.seq}'),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          decoration: BoxDecoration(color: AppColors.coralBg, borderRadius: BorderRadius.circular(AppUi.controlRadius)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p.label}\n${l.notAccepted(p.message)}', style: AppFonts.body(size: 14.5, color: AppColors.coralInk, weight: FontWeight.w600)),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => engine.discard(p.seq), child: Text(l.discard)),
              TextButton(
                onPressed: () async {
                  await engine.retry(p.seq);
                  ref.sendSoon();
                },
                child: Text(l.retry),
              ),
            ]),
          ]),
        ),
    ]);
  }
}

/// The vehicles to choose from, theirs first, as chips.
class VehicleChoice extends StatelessWidget {
  final List<CrewVehicle> vehicles;
  final int? selected;
  final ValueChanged<CrewVehicle> onSelected;
  const VehicleChoice({super.key, required this.vehicles, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final v in vehicles)
          ChoiceChip(
            key: ValueKey('vehicle-${v.id}'),
            label: Padding(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2), child: Text(v.code)),
            labelStyle: AppFonts.body(size: 15.5, weight: FontWeight.w700, color: v.id == selected ? AppColors.onPrimary : AppColors.ink),
            selected: v.id == selected,
            selectedColor: AppColors.primary,
            showCheckmark: false,
            avatar: v.mine ? Icon(Icons.star, size: 16, color: v.id == selected ? AppColors.onPrimary : AppColors.goldDark) : null,
            onSelected: (_) => onSelected(v),
          ),
      ]);
}

/// "12-11-2026" or "12-11-2026 – 14-11-2026".
String fmtDays(DateTime? from, DateTime? to) =>
    to == null || from == null || to == from ? fmtDate(from) : '${fmtDate(from)} – ${fmtDate(to)}';
