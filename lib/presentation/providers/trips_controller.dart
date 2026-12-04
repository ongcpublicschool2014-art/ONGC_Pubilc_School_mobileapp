import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/api_error.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/trip_repository.dart';
import 'auth_controller.dart';
import 'core_providers.dart';
import 'notice_providers.dart';

/// The day's trips of the signed-in crew member: the phone's copy at once,
/// then the server's when there is signal. The day is the school's today
/// (from the server, so a wrong phone clock does not show the wrong trips).
class TripsController extends AsyncNotifier<TripsView> {
  @override
  Future<TripsView> build() async {
    final session = ref.watch(authControllerProvider.select((a) => a.session?.token));
    final date = _today();
    final cached = await ref.read(tripRepositoryProvider).cached(date);
    if (session != null) Future.microtask(refresh);
    return cached;
  }

  String _today() {
    final serverToday = ref.read(authControllerProvider).session?.me['today'];
    final d = DateTime.tryParse('${serverToday ?? ''}');
    final now = ref.read(clockProvider)();
    // the session's "today" is from sign-in; once the phone's date has moved
    // past it, the phone's date is the newer one
    return isoDate(d == null || d.isBefore(DateTime(now.year, now.month, now.day)) ? now : d);
  }

  Future<void> refresh() async {
    final auth = ref.read(authControllerProvider);
    final token = auth.session?.token;
    if (token == null) return;
    final repo = ref.read(tripRepositoryProvider);
    final date = state.valueOrNull?.date ?? _today();
    try {
      final view = await repo.refresh(token, date);
      state = AsyncData(view);
      // a trip run by another bus, or cancelled: a notification (phase 5)
      try {
        await ref.read(decisionWatcherProvider).trips(view.raw);
      } catch (_) {}
    } on ApiError catch (e) {
      if (e.sessionEnded) {
        await ref.read(authControllerProvider.notifier).sessionEnded();
        return;
      }
      final cached = await repo.cached(date);
      state = AsyncData(cached.withError(e));
    }
  }
}

final tripsControllerProvider = AsyncNotifierProvider<TripsController, TripsView>(TripsController.new);
