import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/enums/transport_enums.g.dart';
import '../../l10n/app_localizations.dart';

// the km and rupee formats moved to the formatters (the notifications use them too)
export '../../core/utils/formatters.dart' show fmtKm, fmtRupees;

/// Words and colours for the server's codes (generated enums).
extension CrewLabels on AppLocalizations {
  String tripStatus(TripStatus? s) => switch (s) {
        TripStatus.scheduled => statusScheduled,
        TripStatus.inProgress => statusInProgress,
        TripStatus.completed => statusCompleted,
        TripStatus.cancelled => statusCancelled,
        TripStatus.aborted => statusAborted,
        null => '-',
      };

  String role(TripStaffDutyRole? r) => switch (r) {
        TripStaffDutyRole.driver => roleDriver,
        TripStaffDutyRole.attender => roleAttender,
        TripStaffDutyRole.conductor => roleConductor,
        TripStaffDutyRole.supervisor => roleSupervisor,
        null => '-',
      };

  String direction(TripDirection? d) => d == TripDirection.drop ? drop : pickup;

  String reason(TripStatusReasonCode? r) => switch (r) {
        TripStatusReasonCode.breakdown => reasonBreakdown,
        TripStatusReasonCode.accident => reasonAccident,
        TripStatusReasonCode.noDriver => reasonNoDriver,
        TripStatusReasonCode.holiday => reasonHoliday,
        TripStatusReasonCode.weather => reasonWeather,
        TripStatusReasonCode.roadBlock => reasonRoadBlock,
        TripStatusReasonCode.strike => reasonStrike,
        TripStatusReasonCode.vehicleUnavailable => reasonVehicleUnavailable,
        TripStatusReasonCode.medical => reasonMedical,
        TripStatusReasonCode.other || null => reasonOther,
      };

  String expenseType(TripExpenseType? t) => switch (t) {
        TripExpenseType.toll => expenseToll,
        TripExpenseType.parking => expenseParking,
        TripExpenseType.puncture => expensePuncture,
        TripExpenseType.wash => expenseWash,
        TripExpenseType.minorRepair => expenseMinorRepair,
        TripExpenseType.foodAllowance => expenseFoodAllowance,
        TripExpenseType.policeChallan => expensePoliceChallan,
        TripExpenseType.other || null => expenseOther,
      };

  String payMode(TripExpensePaymentMode m) => switch (m) {
        TripExpensePaymentMode.cash => payCash,
        TripExpensePaymentMode.fastag => payFastag,
        TripExpensePaymentMode.upi => payUpi,
        TripExpensePaymentMode.card => payCard,
        TripExpensePaymentMode.credit => payCredit,
      };

  String approval(TripExpenseApprovalStatus? s) => switch (s) {
        TripExpenseApprovalStatus.approved => approvalApproved,
        TripExpenseApprovalStatus.rejected => approvalRejected,
        TripExpenseApprovalStatus.reimbursed => approvalReimbursed,
        _ => approvalPending,
      };

  String event(TripEventType t) => switch (t) {
        TripEventType.sos => eventSos,
        TripEventType.breakdown => eventBreakdown,
        TripEventType.accident => eventAccident,
        _ => reasonOther,
      };

  /// Where a rider is now (the roster's tag).
  String riderStatus(TripStudentStatus s) => switch (s) {
        TripStudentStatus.expected => riderExpected,
        TripStudentStatus.boarded => riderBoarded,
        TripStudentStatus.alighted => riderAlighted,
        TripStudentStatus.absent => riderAbsent,
        TripStudentStatus.noShow => riderNoShow,
        TripStudentStatus.parentPickup => riderParentPickup,
        TripStudentStatus.returnedToSchool => riderReturned,
      };

  /// What marking a rider [s] says, in the trip's words (a drop boards at
  /// school; a pickup gets off at school).
  String riderMark(TripStudentStatus s, TripDirection? d) => switch (s) {
        TripStudentStatus.boarded => d == TripDirection.drop ? markBoardedAtSchool : markBoarded,
        TripStudentStatus.alighted => d == TripDirection.drop ? markDropped : markOffAtSchool,
        TripStudentStatus.returnedToSchool => markReturned,
        TripStudentStatus.parentPickup => markParentPickup,
        TripStudentStatus.absent => markAbsent,
        TripStudentStatus.noShow => markNoShow,
        TripStudentStatus.expected => markClear,
      };

  String extraReason(TripStudentExtraReason? r) => switch (r) {
        TripStudentExtraReason.ownBusBreakdown => xrOwnBusBreakdown,
        TripStudentExtraReason.missedOwnBus => xrMissedOwnBus,
        TripStudentExtraReason.parentRequest => xrParentRequest,
        TripStudentExtraReason.schoolEvent => xrSchoolEvent,
        TripStudentExtraReason.emergency => xrEmergency,
        TripStudentExtraReason.other || null => xrOther,
      };

  // the crew member's records (transport_37)
  String leaveKind(StaffLeaveType? t) => switch (t) {
        StaffLeaveType.casual => leaveCasual,
        StaffLeaveType.sick => leaveSick,
        StaffLeaveType.earned => leaveEarned,
        StaffLeaveType.emergency => leaveEmergency,
        StaffLeaveType.other || null => leaveOther,
      };

  String leaveStatus(StaffLeaveStatus? s, {bool takenBack = false}) => switch (s) {
        StaffLeaveStatus.approved => stApproved,
        StaffLeaveStatus.rejected => stRejected,
        StaffLeaveStatus.cancelled => takenBack ? stTakenBack : stWithdrawn,
        _ => stApplied,
      };

  String fuelPay(FuelLogPaymentMode m) => switch (m) {
        FuelLogPaymentMode.cash => payCash,
        FuelLogPaymentMode.card => payCard,
        FuelLogPaymentMode.upi => payUpi,
        FuelLogPaymentMode.fuelCard => payFuelCard,
        FuelLogPaymentMode.credit => payCredit,
      };

  /// The office's check of a fuel fill or a service record.
  String checkStatus(String? code) => switch (code) {
        'VERIFIED' => vfVerified,
        'REJECTED' => vfRejected,
        _ => vfPending,
      };

  String serviceType(VehicleServiceType? t) => switch (t) {
        VehicleServiceType.periodic => svcPeriodic,
        VehicleServiceType.repair => svcRepair,
        VehicleServiceType.tyre => svcTyre,
        VehicleServiceType.battery => svcBattery,
        VehicleServiceType.accident => svcAccident,
        VehicleServiceType.other || null => svcOther,
      };

  String serviceStatus(VehicleServiceStatus? s) => switch (s) {
        VehicleServiceStatus.inWorkshop => ssInWorkshop,
        VehicleServiceStatus.completed => ssCompleted,
        VehicleServiceStatus.cancelled => ssCancelled,
        _ => ssReported,
      };

  String vcWhy(VehicleChangeRequestReasonCode? r) => switch (r) {
        VehicleChangeRequestReasonCode.service => vcrService,
        VehicleChangeRequestReasonCode.breakdown => vcrBreakdown,
        VehicleChangeRequestReasonCode.accident => vcrAccident,
        VehicleChangeRequestReasonCode.docExpired => vcrDocExpired,
        VehicleChangeRequestReasonCode.noDriver => vcrNoDriver,
        VehicleChangeRequestReasonCode.other || null => vcrOther,
      };

  String vcStatus(VehicleChangeRequestStatus? s) => switch (s) {
        VehicleChangeRequestStatus.approved => stApproved,
        VehicleChangeRequestStatus.rejected => stRejected,
        VehicleChangeRequestStatus.cancelled => stWithdrawn,
        VehicleChangeRequestStatus.closed => stClosed,
        _ => stApplied,
      };

  String docType(StaffDocumentDocType? t) => switch (t) {
        StaffDocumentDocType.drivingLicence => docLicence,
        StaffDocumentDocType.psvBadge => docPsvBadge,
        StaffDocumentDocType.medicalFitness => docMedical,
        StaffDocumentDocType.policeVerification => docPolice,
        StaffDocumentDocType.idProof => docIdProof,
        StaffDocumentDocType.training => docTraining,
        _ => docOther,
      };

  String relation(TripStudentHandoverRelation r) => switch (r) {
        TripStudentHandoverRelation.father => relFather,
        TripStudentHandoverRelation.mother => relMother,
        TripStudentHandoverRelation.guardian => relGuardian,
        TripStudentHandoverRelation.grandparent => relGrandparent,
        TripStudentHandoverRelation.sibling => relSibling,
        TripStudentHandoverRelation.relative => relRelative,
        TripStudentHandoverRelation.other => relOther,
      };
}

/// (text colour, background) of what the office decided: waiting (gold),
/// yes (green), no (coral), withdrawn or closed (grey).
(Color, Color) decisionColors(String? code) => switch (code) {
      'APPROVED' || 'VERIFIED' || 'REIMBURSED' || 'COMPLETED' => (AppColors.primaryDark, AppColors.primarySoft),
      'REJECTED' => (AppColors.coralInk, AppColors.coralBg),
      'CANCELLED' || 'CLOSED' => (AppColors.ink2, AppColors.segmentBg),
      _ => (AppColors.goldInk, AppColors.goldSoft),
    };

/// (text colour, background) of a rider's status.
(Color, Color) riderColors(TripStudentStatus s) => switch (s) {
      TripStudentStatus.boarded => (AppColors.onPrimary, AppColors.primary),
      TripStudentStatus.alighted || TripStudentStatus.returnedToSchool => (AppColors.primaryDark, AppColors.primarySoft),
      TripStudentStatus.absent || TripStudentStatus.noShow => (AppColors.coralInk, AppColors.coralBg),
      TripStudentStatus.parentPickup => (AppColors.goldInk, AppColors.goldSoft),
      TripStudentStatus.expected => (AppColors.ink2, AppColors.segmentBg),
    };


/// (text colour, background) of a trip status.
(Color, Color) tripStatusColors(TripStatus? s) => switch (s) {
      TripStatus.inProgress => (AppColors.primaryDark, AppColors.primarySoft),
      TripStatus.completed => (AppColors.ink2, AppColors.segmentBg),
      TripStatus.cancelled || TripStatus.aborted => (AppColors.coralInk, AppColors.coralBg),
      _ => (AppColors.goldInk, AppColors.goldSoft),
    };

/// A small rounded tag.
class Tag extends StatelessWidget {
  final String text;
  final Color fg, bg;
  final IconData? icon;
  const Tag(this.text, {super.key, required this.fg, required this.bg, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 4)],
          Flexible(
            child: Text(text, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}
