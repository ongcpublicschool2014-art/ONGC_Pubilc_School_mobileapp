import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_ui.dart';
import '../../core/enums/transport_enums.g.dart';
import '../../data/models/checklist.dart';
import '../../l10n/app_localizations.dart';
import '../providers/core_providers.dart';

/// A heading over a block of a form.
class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(text, style: AppFonts.heading(size: 19)),
      );
}

/// A coral line under a field (the reason it cannot be saved).
class FieldError extends StatelessWidget {
  final String? text;
  const FieldError(this.text, {super.key});

  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(text!, style: AppFonts.body(size: 14, color: AppColors.coralInk, weight: FontWeight.w600)),
        );
}

/// The odometer: digits (one decimal), big, with the number keypad.
class KmField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? helper, errorText;
  final ValueChanged<String>? onChanged;
  final Key? fieldKey;
  const KmField({super.key, required this.controller, required this.label, this.helper, this.errorText, this.onChanged, this.fieldKey});

  @override
  Widget build(BuildContext context) => TextField(
        key: fieldKey,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(9)],
        style: AppFonts.body(size: 26, weight: FontWeight.w800, letterSpacing: 1),
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          helperMaxLines: 2,
          errorText: errorText,
          errorMaxLines: 3,
          prefixIcon: const Icon(Icons.speed),
          suffixText: 'km',
        ),
        onChanged: onChanged,
      );
}

/// A photo the form needs (meter, bill, checklist item): "Take photo", then
/// the picture with "Take again". The photo is kept on the phone at once
/// (PhotoStore) and goes with the write when there is signal.
class PhotoField extends ConsumerStatefulWidget {
  final String kind; // odometer, bill, checklist, event
  final String label;
  final String? photoId;
  final ValueChanged<String?> onChanged;
  final String? errorText;
  final Key? buttonKey;
  const PhotoField({
    super.key,
    required this.kind,
    required this.label,
    required this.photoId,
    required this.onChanged,
    this.errorText,
    this.buttonKey,
  });

  @override
  ConsumerState<PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends ConsumerState<PhotoField> {
  Uint8List? _bytes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final id = widget.photoId;
    if (id != null) ref.read(photoStoreProvider).bytes(id).then((b) => mounted ? setState(() => _bytes = b) : null);
  }

  Future<void> _take() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(photoTakerProvider)();
      if (bytes == null) return;
      final store = ref.read(photoStoreProvider);
      final id = await store.save(widget.kind, bytes);
      final old = widget.photoId;
      if (old != null) await store.forget(old);
      if (!mounted) return;
      setState(() => _bytes = bytes);
      widget.onChanged(id);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.photoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final has = widget.photoId != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (has && _bytes != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(AppUi.controlRadius),
          child: Image.memory(_bytes!, height: 170, fit: BoxFit.cover, gaplessPlayback: true),
        ),
        const SizedBox(height: 8),
      ],
      SizedBox(
        height: AppUi.tap,
        child: OutlinedButton.icon(
          key: widget.buttonKey,
          onPressed: _busy ? null : _take,
          icon: _busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
              : Icon(has ? Icons.cameraswitch_outlined : Icons.photo_camera_outlined),
          label: Text(has ? '${widget.label} · ${l.retakePhoto}' : '${widget.label} · ${l.takePhoto}'),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: widget.errorText != null ? AppColors.coral : AppColors.primaryLine, width: 1.5),
          ),
        ),
      ),
      FieldError(widget.errorText),
    ]);
  }
}

/// One checklist item: three big buttons (OK, Not OK, N/A); "Not OK" asks
/// what is wrong; an item that needs a photo has the photo button.
class ChecklistTile extends StatefulWidget {
  final ChecklistItem item;
  final ChecklistAnswer? answer;
  final ValueChanged<ChecklistAnswer> onChanged;
  final bool showErrors;
  const ChecklistTile({super.key, required this.item, required this.answer, required this.onChanged, this.showErrors = false});

  @override
  State<ChecklistTile> createState() => _ChecklistTileState();
}

class _ChecklistTileState extends State<ChecklistTile> {
  late final TextEditingController _remarks = TextEditingController(text: widget.answer?.remarks ?? '');

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  void _set(TripChecklistResult r, {String? photoId, bool keepPhoto = true}) => widget.onChanged(ChecklistAnswer(
        widget.item.id,
        r,
        remarks: r == TripChecklistResult.fail ? _remarks.text : '',
        photoId: keepPhoto ? (photoId ?? widget.answer?.photoId) : photoId,
      ));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = widget.answer;
    final i = widget.item;
    final missing = widget.showErrors && i.mandatory && a == null;
    final noRemarks = widget.showErrors && a?.result == TripChecklistResult.fail && a!.remarks.trim().isEmpty;
    final noPhoto = widget.showErrors && i.needsPhoto && a != null && a.result != TripChecklistResult.na && a.photoId == null;
    return Card(
      key: ValueKey('check-${i.id}'),
      margin: const EdgeInsets.only(bottom: AppUi.gap),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.radius),
        side: BorderSide(color: missing ? AppColors.coral : AppColors.line, width: missing ? 1.5 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: i.text),
              if (i.mandatory) const TextSpan(text: ' *', style: TextStyle(color: AppColors.coral)),
            ]),
            style: AppFonts.body(size: 17, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(children: [
            for (final (r, text, fg, bg) in [
              (TripChecklistResult.ok, l.answerOk, AppColors.primaryDark, AppColors.primarySoft),
              (TripChecklistResult.fail, l.answerFail, AppColors.coralInk, AppColors.coralBg),
              (TripChecklistResult.na, l.answerNa, AppColors.ink2, AppColors.segmentBg),
            ]) ...[
              Expanded(
                child: SizedBox(
                  height: AppUi.tap - 4,
                  child: OutlinedButton(
                    key: ValueKey('check-${i.id}-${r.code}'),
                    onPressed: () => _set(r),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: a?.result == r ? bg : null,
                      foregroundColor: a?.result == r ? fg : AppColors.ink2,
                      side: BorderSide(color: a?.result == r ? fg : AppColors.fieldBorder, width: a?.result == r ? 2 : 1),
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              if (r != TripChecklistResult.na) const SizedBox(width: 8),
            ],
          ]),
          if (a?.result == TripChecklistResult.fail) ...[
            const SizedBox(height: 10),
            TextField(
              key: ValueKey('check-${i.id}-remarks'),
              controller: _remarks,
              maxLength: 300,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(labelText: l.whatIsWrong, counterText: '', errorText: noRemarks ? l.writeWhatIsWrong : null),
              onChanged: (_) => _set(TripChecklistResult.fail),
            ),
          ],
          if (i.needsPhoto && a != null && a.result != TripChecklistResult.na) ...[
            const SizedBox(height: 10),
            PhotoField(
              kind: 'checklist',
              label: l.takePhoto,
              photoId: a.photoId,
              errorText: noPhoto ? l.photoNeeded : null,
              onChanged: (id) => _set(a.result, photoId: id, keepPhoto: false),
            ),
          ],
          if (missing) FieldError(l.answerMarked),
        ]),
      ),
    );
  }
}

/// Big choice chips for a code list (reason, expense type, payment mode).
class ChoiceWrap<T> extends StatelessWidget {
  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final String keyPrefix;
  const ChoiceWrap({super.key, required this.values, required this.selected, required this.label, required this.onSelected, this.keyPrefix = 'choice'});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final v in values)
          ChoiceChip(
            key: ValueKey('$keyPrefix-${v is Enum ? v.name : v}'),
            label: Padding(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2), child: Text(label(v))),
            labelStyle: AppFonts.body(size: 15.5, weight: FontWeight.w700, color: v == selected ? AppColors.onPrimary : AppColors.ink),
            selected: v == selected,
            selectedColor: AppColors.primary,
            showCheckmark: false,
            onSelected: (_) => onSelected(v),
          ),
      ]);
}
