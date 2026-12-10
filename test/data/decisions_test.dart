import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/data/models/records.dart';
import 'package:fit_transport_crew/presentation/widgets/labels.dart';
import 'package:fit_transport_crew/data/repositories/decision_watcher.dart';
import 'package:fit_transport_crew/l10n/app_localizations.dart';
import 'package:fit_transport_crew/presentation/providers/auth_controller.dart';
import 'package:fit_transport_crew/presentation/providers/core_providers.dart';
import 'package:fit_transport_crew/presentation/providers/sync_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// What the office decided, as notifications (master prompt: "push on
/// decision"; phase 5 with no Firebase): the first look after signing in only
/// remembers; then a request that waited and is decided is news, once.
void main() {
  late AppDatabase db;
  final shown = <(String, String)>[];

  setUp(() {
    db = memoryDb();
    shown.clear();
    shownNotices.clear();
  });
  tearDown(() => db.close());

  DecisionWatcher watcher([String lang = 'en']) => DecisionWatcher(
        db: db,
        show: (id, title, body) async => shown.add((title, body)),
        texts: () => lookupAppLocalizations(Locale(lang)),
      );

  /// sampleRequests with a leave waiting (71) and an expense waiting.
  Map<String, dynamic> waiting() => sampleRequests()
    ..['leaves'] = [
      ...sampleRequests()['leaves'] as List,
      {'staff_leave_id': 71, 'from_date': '2026-12-01', 'to_date': '2026-12-02', 'leave_type': 'CASUAL', 'status': 'APPLIED'},
    ];

  /// The office's answers: the leave approved, the fuel rejected, the vehicle change
  /// approved with BUS-09, the reported problem checked (no news).
  Map<String, dynamic> decided() {
    final r = waiting();
    (r['leaves'] as List)[1] = {...(r['leaves'] as List)[1] as Map<String, dynamic>, 'status': 'APPROVED', 'decision_remarks': 'Enjoy'};
    r['fuel'] = [{...(r['fuel'] as List).first as Map<String, dynamic>, 'verify_status': 'REJECTED', 'verify_remarks': 'Bill missing'}];
    r['services'] = [{...(r['services'] as List).first as Map<String, dynamic>, 'verify_status': 'VERIFIED'}];
    r['vehicle_changes'] = [
      {...(r['vehicle_changes'] as List).first as Map<String, dynamic>, 'status': 'APPROVED', 'alternate_vehicle_code': 'BUS-09'},
    ];
    return r;
  }

  List<Map<String, dynamic>> expense(String status) => [
        {'expense_id': 5, 'amount': 120, 'expense_date': '2026-11-30', 'expense_type': 'TOLL', 'approval_status': status},
      ];

  test('records: the first look remembers; then leave, fuel, vehicle change and expense decisions are news, once', () async {
    final w = watcher();
    expect(await w.records(waiting(), expenses: expense('PENDING')), isEmpty);
    expect(shown, isEmpty);

    final news = await w.records(decided(), expenses: expense('APPROVED'));
    expect(news.map((n) => n.title), ['Leave approved', 'Fuel entry not accepted', 'Alternate vehicle approved', 'Expense approved']);
    expect(shown.map((s) => s.$2), [
      '01-12-2026 – 02-12-2026\nOffice: Enjoy',
      'BUS-07 · 30-11-2026 · ₹3,700\nOffice: Bill missing',
      'BUS-09 runs instead of BUS-07.',
      '₹120 · 30-11-2026',
    ]);

    // the same again: nothing new; without the expenses fetched, they are remembered
    expect(await w.records(decided()), isEmpty);
    expect(await w.records(decided(), expenses: expense('REIMBURSED')), hasLength(1));
    expect(shown.last.$1, 'Expense paid back');
  });

  test('an approved leave the office takes back is news, and the leave says so', () async {
    final w = watcher();
    expect(await w.records(sampleRequests()), isEmpty);
    final r = sampleRequests();
    final back = {...(r['leaves'] as List).first as Map<String, dynamic>, 'status': 'CANCELLED', 'decided_at': '2026-12-01T09:00:00Z',
                  'decision_remarks': 'Needed on the trips'};
    r['leaves'] = [back];
    final news = await w.records(r);
    expect(news.map((n) => (n.title, n.body)), [('Leave taken back by the office', '20-11-2026 – 21-11-2026\nOffice: Needed on the trips')]);
    expect(LeaveEntry.fromJson(back).takenBack, isTrue);
    expect(lookupAppLocalizations(const Locale('en')).leaveStatus(LeaveEntry.fromJson(back).status, takenBack: true), 'Taken back by the office');
    expect(LeaveEntry.fromJson({...back, 'decided_at': null}).takenBack, isFalse, reason: 'withdrawn by the crew member');
  });

  test('trips: another bus or a cancelled trip is news; in Tamil when the app is in Tamil', () async {
    final w = watcher('ta');
    expect(await w.trips([sampleTrip(id: 41)]), isEmpty);
    var news = await w.trips([
      {...sampleTrip(id: 41), 'vehicle_code': 'BUS-09', 'original_vehicle_code': 'BUS-07'},
      {...sampleTrip(id: 43), 'status': 'CANCELLED'}, // new and cancelled already: not news
    ]);
    expect(news.map((n) => (n.title, n.body)), [('R5-P-க்கு வேறு பேருந்து', 'BUS-07-க்குப் பதிலாக BUS-09 ஓடும்.')]);

    news = await w.trips([
      {...sampleTrip(id: 41), 'vehicle_code': 'BUS-09', 'original_vehicle_code': 'BUS-07', 'status': 'CANCELLED', 'cancel_reason': 'Rain'},
      {...sampleTrip(id: 43), 'status': 'CANCELLED'},
    ]);
    expect(news.map((n) => (n.title, n.body)), [('R5-P பயணம் ரத்து', 'Rain')]);
  });

  test('the open app looks again (every 10 minutes, and when it comes back) and shows the news', () async {
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final api = FakeCrewApi()
      ..requestsReply = waiting()
      ..expensesReply = {'expenses': expense('PENDING')};
    final c = ProviderContainer(overrides: [...testOverrides(api: api, keys: keys, db: db), clockProvider.overrideWithValue(() => DateTime(2026, 12, 1, 6, 45))]);
    addTearDown(c.dispose);
    c.read(authControllerProvider);
    await pumpEventQueue();
    expect(c.read(authControllerProvider).status, AuthStatus.signedIn);

    await c.read(syncCoordinatorProvider).lookForNews();
    expect(shownNotices, isEmpty, reason: 'the first look only remembers');

    api
      ..requestsReply = decided()
      ..expensesReply = {'expenses': expense('REJECTED')};
    await c.read(syncCoordinatorProvider).lookForNews();
    expect(shownNotices.map((n) => n.$1), ['Leave approved', 'Fuel entry not accepted', 'Alternate vehicle approved', 'Expense not approved']);
    expect(api.calls.where((x) => x == 'expenses'), hasLength(2));
  });
}
