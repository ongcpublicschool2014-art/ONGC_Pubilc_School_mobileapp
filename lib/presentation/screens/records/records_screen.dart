import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/routes.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../data/models/records.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/records_providers.dart';
import '../../widgets/record_widgets.dart';

/// "My work" (master prompt, phase 4): the crew member's leave, fuel fills,
/// vehicle service, alternate vehicles and their month (trips, km,
/// expenses, documents). Each shows how many wait for the office.
class RecordsScreen extends ConsumerWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final r = ref.watch(crewRequestsProvider).valueOrNull ?? const CrewRequests();
    String summary(int waiting, bool any) => waiting > 0 ? l.waitingCount(waiting) : (any ? '' : l.nothingYet);
    return Scaffold(
      appBar: AppBar(title: Text(l.recordsTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.read(recordsControllerProvider.notifier).refresh(),
        child: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
          const AsOfNote(),
          const RecordProblems(),
          _HubTile(
            tileKey: 'hub-leave',
            icon: Icons.beach_access_outlined,
            title: l.leaveTitle,
            subtitle: summary(r.leaves.where((x) => x.status == StaffLeaveStatus.applied).length, r.leaves.isNotEmpty),
            route: Routes.leave,
          ),
          _HubTile(
            tileKey: 'hub-fuel',
            icon: Icons.local_gas_station_outlined,
            title: l.fuelTitle,
            subtitle: summary(r.fuel.where((x) => x.verify == FuelLogVerifyStatus.pending).length, r.fuel.isNotEmpty),
            route: Routes.fuel,
          ),
          _HubTile(
            tileKey: 'hub-service',
            icon: Icons.build_outlined,
            title: l.serviceTitle,
            subtitle: summary(r.services.where((x) => x.verify == VehicleServiceVerifyStatus.pending).length, r.services.isNotEmpty),
            route: Routes.service,
          ),
          _HubTile(
            tileKey: 'hub-vehicle-change',
            icon: Icons.swap_horiz,
            title: l.vcTitle,
            subtitle: summary(r.vehicleChanges.where((x) => x.status == VehicleChangeRequestStatus.requested).length, r.vehicleChanges.isNotEmpty),
            route: Routes.vehicleChange,
          ),
          _HubTile(tileKey: 'hub-month', icon: Icons.insights_outlined, title: l.monthTitle, subtitle: '', route: Routes.month),
        ]),
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  final String tileKey, title, subtitle, route;
  final IconData icon;
  const _HubTile({required this.tileKey, required this.icon, required this.title, required this.subtitle, required this.route});

  @override
  Widget build(BuildContext context) => Card(
        key: ValueKey(tileKey),
        margin: const EdgeInsets.only(bottom: AppUi.gap),
        child: ListTile(
          minVerticalPadding: 14,
          leading: Icon(icon, color: AppColors.primary, size: 30),
          title: Text(title, style: AppFonts.body(size: 17, weight: FontWeight.w700)),
          subtitle: subtitle.isEmpty ? null : Text(subtitle, style: AppFonts.body(size: 14.5, color: AppColors.goldInk, weight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(route),
        ),
      );
}
