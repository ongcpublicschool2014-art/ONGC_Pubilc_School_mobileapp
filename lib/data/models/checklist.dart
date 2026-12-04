import '../../core/enums/transport_enums.g.dart';
import '../../core/utils/formatters.dart';

/// One check of the school's list (tr_checklist_item, set in the desktop
/// app's Transport Setup): answered before the trip starts (pre-trip) or
/// when it ends (post-trip, e.g. "no child is left in the bus").
class ChecklistItem {
  final int id;
  final ChecklistItemPhase? phase;
  final String code, text;
  final ChecklistItemAppliesTo? appliesTo;
  final ChecklistItemForRole? forRole;
  final bool mandatory, needsPhoto;
  final int sortOrder;

  const ChecklistItem({
    required this.id,
    required this.phase,
    required this.text,
    this.code = '',
    this.appliesTo = ChecklistItemAppliesTo.any,
    this.forRole = ChecklistItemForRole.driver,
    this.mandatory = true,
    this.needsPhoto = false,
    this.sortOrder = 0,
  });

  factory ChecklistItem.fromJson(Map<String, dynamic> j) => ChecklistItem(
        id: asInt(j['item_id']) ?? 0,
        phase: ChecklistItemPhase.fromCode(j['phase']),
        code: asText(j['item_code']),
        text: asText(j['item_text']),
        appliesTo: ChecklistItemAppliesTo.fromCode(j['applies_to']) ?? ChecklistItemAppliesTo.any,
        forRole: ChecklistItemForRole.fromCode(j['for_role']) ?? ChecklistItemForRole.driver,
        mandatory: j['is_mandatory'] != false,
        needsPhoto: j['needs_photo'] == true,
        sortOrder: asInt(j['sort_order']) ?? 0,
      );

  /// Asked on a trip of this way (an item for pickups is not asked on a drop).
  bool askedOn(TripDirection? d) => switch (appliesTo) {
        ChecklistItemAppliesTo.pickup => d == TripDirection.pickup,
        ChecklistItemAppliesTo.drop => d == TripDirection.drop,
        _ => true,
      };
}

/// The school's list from the signed-in crew member's profile (tr_crew_me
/// checklist_items: active items, in order).
List<ChecklistItem> checklistOf(Map<String, dynamic> me) => [
      for (final i in (me['checklist_items'] as List? ?? const [])) ChecklistItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ];

/// The answer to one item: OK, not OK (with what is wrong) or not
/// applicable; [photoId] is a photo taken on this phone and not yet uploaded.
class ChecklistAnswer {
  final int itemId;
  final TripChecklistResult result;
  final String remarks;
  final String? photoId;

  const ChecklistAnswer(this.itemId, this.result, {this.remarks = '', this.photoId});

  /// From the server (tr_crew_trips checklist) or from a write still on the
  /// phone (its photo is then `{"$photo": id}`).
  static ChecklistAnswer? fromJson(Map<String, dynamic> j) {
    final r = TripChecklistResult.fromCode(j['result']);
    final id = asInt(j['item_id']);
    if (r == null || id == null) return null;
    final p = j['photo_url'];
    return ChecklistAnswer(id, r, remarks: asText(j['remarks']), photoId: p is Map ? asText(p[r'$photo']) : null);
  }

  /// As the crew functions take it ([photoId] as a marker the sync engine
  /// swaps for the uploaded photo's link).
  Map<String, dynamic> toPayload() => {
        'item_id': itemId,
        'result': result.code,
        if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
        if (photoId != null) 'photo_url': {r'$photo': photoId},
      };
}

/// What a phase still needs: mandatory items not answered, mandatory items
/// answered "not OK". Not applicable counts as answered (as on the server,
/// transport_core._checklist_gaps).
class ChecklistGaps {
  final List<ChecklistItem> missing, failed;
  const ChecklistGaps(this.missing, this.failed);
  bool get ok => missing.isEmpty && failed.isEmpty;
}

ChecklistGaps checklistGaps(List<ChecklistItem> items, Map<int, ChecklistAnswer> answers, ChecklistItemPhase phase, TripDirection? way) {
  final missing = <ChecklistItem>[], failed = <ChecklistItem>[];
  for (final i in items) {
    if (i.phase != phase || !i.mandatory || !i.askedOn(way)) continue;
    final a = answers[i.id];
    if (a == null) {
      missing.add(i);
    } else if (a.result == TripChecklistResult.fail) {
      failed.add(i);
    }
  }
  return ChecklistGaps(missing, failed);
}

/// The school's rules for the crew app (Transport Setup; tr_crew_me
/// settings). Defaults as the server's.
class CrewRules {
  final bool requireOdometerPhoto, requirePreTripChecklist, requireChildCheck;
  final double maxTripKm, odometerToleranceKm;
  final int startEarlyMinutes;
  final String inchargeMobile;

  /// Riders who are not on the trip's list may be added (transport_36).
  final bool allowOtherVehicleRiders, allowNonEnrolledRiders;

  const CrewRules({
    this.requireOdometerPhoto = true,
    this.requirePreTripChecklist = true,
    this.requireChildCheck = true,
    this.maxTripKm = 150,
    this.odometerToleranceKm = 5,
    this.startEarlyMinutes = 30,
    this.inchargeMobile = '',
    this.allowOtherVehicleRiders = true,
    this.allowNonEnrolledRiders = true,
  });

  bool get mayAddRiders => allowOtherVehicleRiders || allowNonEnrolledRiders;

  factory CrewRules.fromMe(Map<String, dynamic> me) {
    final s = Map<String, dynamic>.from(me['settings'] as Map? ?? const {});
    return CrewRules(
      requireOdometerPhoto: s['require_odometer_photo'] != false,
      requirePreTripChecklist: s['require_pre_trip_checklist'] != false,
      requireChildCheck: s['require_child_check_on_close'] != false,
      maxTripKm: (s['max_trip_km'] as num?)?.toDouble() ?? 150,
      odometerToleranceKm: (s['odometer_tolerance_km'] as num?)?.toDouble() ?? 5,
      startEarlyMinutes: asInt(s['trip_start_early_min']) ?? 30,
      inchargeMobile: asText(s['transport_incharge_mobile']),
      allowOtherVehicleRiders: s['allow_other_vehicle_riders'] != false,
      allowNonEnrolledRiders: s['allow_non_enrolled_riders'] != false,
    );
  }
}
