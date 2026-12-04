import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/notification_service.dart';
import '../../data/repositories/decision_watcher.dart';
import 'core_providers.dart';
import 'language_provider.dart';

/// Shows a notice on the phone (tests keep them in a list).
final noticeShowerProvider = Provider<NoticeShower>((ref) => CrewNotifications.show);

/// What the office decided, as notifications (DecisionWatcher).
final decisionWatcherProvider = Provider<DecisionWatcher>((ref) => DecisionWatcher(
      db: ref.watch(databaseProvider),
      show: ref.watch(noticeShowerProvider),
      texts: () => textsFor(ref.read(languageProvider)),
    ));
