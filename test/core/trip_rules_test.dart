import 'dart:typed_data';

import 'package:fit_transport_crew/core/enums/transport_enums.g.dart';
import 'package:fit_transport_crew/core/services/photo_service.dart';
import 'package:fit_transport_crew/core/utils/trip_rules.dart';
import 'package:fit_transport_crew/data/models/checklist.dart';
import 'package:fit_transport_crew/data/models/trip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../helpers/fakes.dart';

/// The server's trip rules (transport_35) as the phone checks them first.
void main() {
  test('odometer: a typed reading; a start below the last reading less the tolerance; an end below the start or too far', () {
    expect(TripRules.parseKm(' 12345 '), 12345);
    expect(TripRules.parseKm('12345,67'), 12345.7);
    expect(TripRules.parseKm(''), isNull);
    expect(TripRules.parseKm('0'), isNull);
    expect(TripRules.start(null, lastKm: 1000, toleranceKm: 5), OdometerProblem.missing);
    expect(TripRules.start(994.9, lastKm: 1000, toleranceKm: 5), OdometerProblem.belowLast);
    expect(TripRules.start(995, lastKm: 1000, toleranceKm: 5), isNull);
    expect(TripRules.start(10, toleranceKm: 5), isNull, reason: 'a bus with no reading yet');
    expect(TripRules.end(990, startKm: 996, maxKm: 150), OdometerProblem.belowStart);
    expect(TripRules.end(1146.1, startKm: 996, maxKm: 150), OdometerProblem.tooFar);
    expect(TripRules.end(1146, startKm: 996, maxKm: 150), isNull);
  });

  test("a trip starts on its day, from the school's minutes before its planned start", () {
    final t = Trip.fromJson(sampleTrip());
    expect(TripRules.earliestStart(t, 30), DateTime.parse('2026-12-01T06:30:00+05:30'));
    expect(TripRules.isToday(t, DateTime(2026, 12, 1, 6, 40)), isTrue);
    expect(TripRules.isToday(t, DateTime(2026, 12, 2, 6, 40)), isFalse);
    expect(t.isoDay, '2026-12-01');
  });

  test("checklist gaps: the mandatory items of the trip's way; not applicable counts as answered", () {
    final items = checklistOf(sampleMe);
    var g = checklistGaps(items, {}, ChecklistItemPhase.preTrip, TripDirection.pickup);
    expect(g.missing.map((i) => i.id), [1], reason: 'the drop-only item is not asked on a pickup; "clean" is not mandatory');
    g = checklistGaps(items, {1: const ChecklistAnswer(1, TripChecklistResult.fail, remarks: 'soft')}, ChecklistItemPhase.preTrip, TripDirection.pickup);
    expect(g.missing, isEmpty);
    expect(g.failed.map((i) => i.id), [1]);
    expect(checklistGaps(items, {1: const ChecklistAnswer(1, TripChecklistResult.na)}, ChecklistItemPhase.preTrip, TripDirection.pickup).ok, isTrue);
    expect(checklistGaps(items, {}, ChecklistItemPhase.preTrip, TripDirection.drop).missing.map((i) => i.id), [1, 3]);
    expect(checklistGaps(items, {}, ChecklistItemPhase.postTrip, TripDirection.drop).missing.map((i) => i.text), ['No child is left in the bus']);
  });

  test("the school's rules from the profile, the server's defaults without them", () {
    final r = CrewRules.fromMe(sampleMe);
    expect((r.maxTripKm, r.odometerToleranceKm, r.startEarlyMinutes, r.inchargeMobile), (150.0, 5.0, 30, '9876543210'));
    const d = CrewRules();
    final none = CrewRules.fromMe(const {});
    expect((none.requireOdometerPhoto, none.requireChildCheck, none.maxTripKm), (d.requireOdometerPhoto, d.requireChildCheck, d.maxTripKm));
  });

  test('a checklist answer goes with its photo as a marker the sync engine fills in', () {
    const a = ChecklistAnswer(4, TripChecklistResult.fail, remarks: ' cracked ', photoId: 'p1');
    expect(a.toPayload(), {'item_id': 4, 'result': 'FAIL', 'remarks': 'cracked', 'photo_url': {r'$photo': 'p1'}});
    final back = ChecklistAnswer.fromJson({'item_id': 4, 'result': 'FAIL', 'remarks': 'cracked', 'photo_url': {r'$photo': 'p1'}})!;
    expect((back.result, back.photoId), (TripChecklistResult.fail, 'p1'));
    expect(ChecklistAnswer.fromJson({'item_id': 4, 'result': 'MAYBE'}), isNull);
  });

  test('a photo is kept at 200 KB or less, as a JPEG', () {
    final big = img.Image(width: 2400, height: 1800);
    for (final p in big) {
      p
        ..r = (p.x * 7 + p.y * 13) % 256
        ..g = (p.x * p.y) % 256
        ..b = (p.y * 31) % 256;
    }
    final png = Uint8List.fromList(img.encodePng(big));
    expect(png.length, greaterThan(maxPhotoBytes));
    final out = shrinkPhoto(png);
    expect(out.length, lessThanOrEqualTo(maxPhotoBytes));
    expect(out.sublist(0, 2), [0xFF, 0xD8], reason: 'a JPEG');
    final small = Uint8List.fromList(img.encodeJpg(img.Image(width: 40, height: 40)));
    expect(identical(shrinkPhoto(small), small), isTrue, reason: 'a small JPEG is kept as it is');
  });
}
