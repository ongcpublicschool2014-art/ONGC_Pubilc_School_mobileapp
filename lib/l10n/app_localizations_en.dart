// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'FIT Transport Crew';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle =>
      'For school bus drivers, attenders and conductors';

  @override
  String get mobileLabel => 'Mobile number';

  @override
  String get mobileHint => '10-digit mobile number';

  @override
  String get passwordLabel => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInWithOtp => 'Sign in with an OTP';

  @override
  String get signInWithPassword => 'Sign in with your password';

  @override
  String get mobileInvalid => 'Enter your 10-digit mobile number.';

  @override
  String get passwordRequired => 'Enter your password.';

  @override
  String get otpTitle => 'Sign in with an OTP';

  @override
  String get otpWhy =>
      'An OTP is sent by SMS to the mobile number the transport office has for you.';

  @override
  String get sendOtp => 'Send OTP';

  @override
  String otpSentTo(String mobile) {
    return 'Enter the 6-digit OTP sent to $mobile.';
  }

  @override
  String resendIn(int seconds) {
    return 'Send again in $seconds s';
  }

  @override
  String get resend => 'Send again';

  @override
  String get verify => 'Verify';

  @override
  String get otpNotFound =>
      'This mobile number is not registered for the crew app. Ask the transport office.';

  @override
  String otpWait(int seconds) {
    return 'Please wait $seconds seconds before asking again.';
  }

  @override
  String get otpLimit =>
      'Too many OTPs this hour. Try again later, or sign in with your password.';

  @override
  String get otpNotSet =>
      'SMS is not set up yet. Sign in with your password, or ask the transport office.';

  @override
  String get otpFailed => 'The SMS could not be sent. Try again.';

  @override
  String get setPasswordTitle => 'Choose your password';

  @override
  String get setPasswordWhy =>
      'Choose a password only you know. You will sign in with your mobile number and this password.';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Type the new password again';

  @override
  String get passwordRule => '6 or more letters or digits.';

  @override
  String get passwordsDiffer => 'The two passwords are not the same.';

  @override
  String get savePassword => 'Save password';

  @override
  String get passwordSaved => 'Password saved.';

  @override
  String get lockTitle => 'Enter your PIN';

  @override
  String get lockUseFingerprint => 'Use fingerprint';

  @override
  String get lockFingerprintReason => 'Open FIT Transport Crew';

  @override
  String get lockWrongPin => 'Wrong PIN.';

  @override
  String get lockForgot => 'Forgot your PIN? Sign out';

  @override
  String get homeTitle => 'My trips';

  @override
  String get noTrips => 'No trips for you on this day.';

  @override
  String get noTripsWhy =>
      'Your trips appear here once the office has made them (at 9 PM the evening before).';

  @override
  String offlineBanner(String time) {
    return 'No signal. Showing the trips saved at $time.';
  }

  @override
  String get offlineNever =>
      'No signal, and no trips are saved on this phone yet.';

  @override
  String updatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String waitingItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items waiting to send',
      one: '1 item waiting to send',
    );
    return '$_temp0';
  }

  @override
  String get pickup => 'Pickup';

  @override
  String get drop => 'Drop';

  @override
  String get statusScheduled => 'Scheduled';

  @override
  String get statusInProgress => 'On the way';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusAborted => 'Stopped';

  @override
  String get roleDriver => 'Driver';

  @override
  String get roleAttender => 'Attender';

  @override
  String get roleConductor => 'Conductor';

  @override
  String get roleSupervisor => 'Supervisor';

  @override
  String studentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count students',
      one: '1 student',
    );
    return '$_temp0';
  }

  @override
  String staffCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count staff',
      one: '1 staff',
    );
    return '$_temp0';
  }

  @override
  String replacementOf(String vehicle) {
    return 'Replacement trip: $vehicle broke down or was changed';
  }

  @override
  String cancelledBecause(String reason) {
    return 'Cancelled: $reason';
  }

  @override
  String get stops => 'Stops';

  @override
  String get crew => 'Crew';

  @override
  String get you => 'You';

  @override
  String expectedAtStop(int count) {
    return '$count expected';
  }

  @override
  String get navTrips => 'Trips';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appLock => 'App lock';

  @override
  String get appLockWhy => 'Ask for a PIN when the app opens';

  @override
  String get setPin => 'Choose a 4-digit PIN';

  @override
  String get confirmPin => 'Enter the PIN again';

  @override
  String get pinsDiffer => 'The PINs are not the same. Start again.';

  @override
  String get useFingerprint => 'Use fingerprint too';

  @override
  String get changePassword => 'Change password';

  @override
  String get waitingTitle => 'Waiting to send';

  @override
  String get nothingWaiting => 'Nothing waiting: the office has everything.';

  @override
  String get sendNow => 'Send now';

  @override
  String get retry => 'Send again';

  @override
  String get discard => 'Remove';

  @override
  String refused(String reason) {
    return 'Not accepted: $reason';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirm => 'Sign out of FIT Transport Crew?';

  @override
  String signOutLoses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items not sent yet will be lost.',
      one: '1 item not sent yet will be lost.',
    );
    return '$_temp0';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get sessionEnded => 'You were signed out. Please sign in again.';

  @override
  String get maintenance =>
      'The app is being updated. Please try again in a few minutes.';

  @override
  String get noInternet =>
      'No internet connection. Try again when you have signal.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get pullToRefresh => 'Pull down to refresh';

  @override
  String get checkIn => 'Check in';

  @override
  String checkedInAt(String time) {
    return 'Checked in at $time';
  }

  @override
  String get preTripChecklist => 'Pre-trip checklist';

  @override
  String get postTripChecklist => 'Post-trip checks';

  @override
  String checklistProgress(int done, int total) {
    return '$done of $total answered';
  }

  @override
  String get checklistAllOk => 'All checks done';

  @override
  String checklistBlocks(String items) {
    return 'Not OK: $items. The trip cannot start. Call the transport office.';
  }

  @override
  String get startTrip => 'Start trip';

  @override
  String startFrom(String time) {
    return 'Can be started from $time';
  }

  @override
  String notToday(String date) {
    return 'This trip is on $date.';
  }

  @override
  String get endTrip => 'End trip';

  @override
  String get cancelTrip => 'Cancel trip';

  @override
  String get stopTrip => 'Stop trip';

  @override
  String get addExpense => 'Add expense';

  @override
  String get sos => 'SOS';

  @override
  String get driverOnly => 'The driver starts and ends this trip.';

  @override
  String startedAt(String time, String km) {
    return 'Started $time at $km km';
  }

  @override
  String endedAt(String time, String km) {
    return 'Ended $time at $km km';
  }

  @override
  String kmRun(String km) {
    return '$km km';
  }

  @override
  String get waitingToSend => 'Waiting to send';

  @override
  String notAccepted(String reason) {
    return 'Not accepted: $reason';
  }

  @override
  String get fixIt => 'Fix';

  @override
  String get tripExpenses => 'Expenses';

  @override
  String stoppedBecause(String reason) {
    return 'Stopped: $reason';
  }

  @override
  String get checklistBefore => 'Before the trip';

  @override
  String get answerOk => 'OK';

  @override
  String get answerFail => 'Not OK';

  @override
  String get answerNa => 'N/A';

  @override
  String get mustCheck => 'Must be checked';

  @override
  String get whatIsWrong => 'What is wrong?';

  @override
  String get writeWhatIsWrong => 'Write what is wrong.';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get retakePhoto => 'Take again';

  @override
  String get photoNeeded => 'Take a photo.';

  @override
  String get photoFailed => 'The photo could not be taken. Try again.';

  @override
  String get saveChecklist => 'Save checklist';

  @override
  String get answerMarked => 'Answer every item marked *.';

  @override
  String get checklistSaved => 'Checklist saved.';

  @override
  String get noChecklist =>
      'The school has no checks for this part of the trip.';

  @override
  String get startTitle => 'Start the trip';

  @override
  String get odometerLabel => 'Odometer reading (km)';

  @override
  String lastReading(String vehicle, String km) {
    return 'Last reading of $vehicle: $km km';
  }

  @override
  String get odometerMissing => 'Enter the odometer reading.';

  @override
  String odometerBelowLast(String km) {
    return 'This is below $km km, the bus\'s last reading. Check the meter.';
  }

  @override
  String odometerBelowStart(String km) {
    return 'This is below the start reading ($km km).';
  }

  @override
  String odometerTooFar(String km, String max) {
    return '$km km in one trip is more than the limit of $max km. Check the meter.';
  }

  @override
  String get meterPhoto => 'Photo of the meter';

  @override
  String get meterPhotoNeeded => 'Take a photo of the meter.';

  @override
  String tooEarly(String time) {
    return 'This trip can be started from $time.';
  }

  @override
  String get tripStarted => 'Trip started.';

  @override
  String get savedWillSend =>
      'Saved on the phone. It goes to the office when there is signal.';

  @override
  String get endTitle => 'End the trip';

  @override
  String thisTripKm(String km) {
    return '$km km this trip';
  }

  @override
  String get beforeYouEnd => 'Before you end';

  @override
  String stillOnBus(String what, String names) {
    return '$what: $names';
  }

  @override
  String get closeCheckOffline =>
      'No signal now: who is still marked on the bus is checked when this is sent.';

  @override
  String get nobodyOnBus => 'Nobody is marked on the bus.';

  @override
  String get postChecksNeeded => 'Answer the post-trip checks.';

  @override
  String get tripEnded => 'Trip ended.';

  @override
  String get cancelTitle => 'Cancel this trip';

  @override
  String get cancelWhy =>
      'The trip has not started. The office and the parents see it as cancelled.';

  @override
  String get stopTitle => 'Stop this trip';

  @override
  String get stopWhy =>
      'The trip has started and cannot go on (a breakdown, an accident). Make sure every child is safe and call the transport office.';

  @override
  String get reasonLabel => 'Reason';

  @override
  String get chooseReason => 'Choose the reason.';

  @override
  String get whatHappened => 'What happened';

  @override
  String get writeWhatHappened => 'Write what happened.';

  @override
  String get tripCancelled => 'Trip cancelled.';

  @override
  String get tripStopped => 'Trip stopped.';

  @override
  String get reasonBreakdown => 'Breakdown';

  @override
  String get reasonAccident => 'Accident';

  @override
  String get reasonNoDriver => 'No driver';

  @override
  String get reasonHoliday => 'Holiday';

  @override
  String get reasonWeather => 'Weather';

  @override
  String get reasonRoadBlock => 'Road blocked';

  @override
  String get reasonStrike => 'Strike';

  @override
  String get reasonVehicleUnavailable => 'Vehicle not available';

  @override
  String get reasonMedical => 'Medical';

  @override
  String get reasonOther => 'Other';

  @override
  String get expenseTitle => 'Add expense';

  @override
  String get expenseFor => 'What for';

  @override
  String get chooseExpenseType => 'Choose what the expense is for.';

  @override
  String get amountLabel => 'Amount (₹)';

  @override
  String get amountInvalid => 'Enter the amount (up to ₹1,00,000).';

  @override
  String get paidBy => 'Paid by';

  @override
  String get billNo => 'Bill number (if any)';

  @override
  String get billPhoto => 'Photo of the bill';

  @override
  String get remarksLabel => 'Remarks';

  @override
  String get otherNeedsRemarks => 'Write what it was for.';

  @override
  String get saveExpense => 'Save expense';

  @override
  String get expenseSaved => 'Expense saved.';

  @override
  String get expenseToll => 'Toll';

  @override
  String get expenseParking => 'Parking';

  @override
  String get expensePuncture => 'Puncture';

  @override
  String get expenseWash => 'Wash';

  @override
  String get expenseMinorRepair => 'Small repair';

  @override
  String get expenseFoodAllowance => 'Food allowance';

  @override
  String get expensePoliceChallan => 'Police fine';

  @override
  String get expenseOther => 'Other';

  @override
  String get payCash => 'Cash';

  @override
  String get payFastag => 'FASTag';

  @override
  String get payUpi => 'UPI';

  @override
  String get payCard => 'Card';

  @override
  String get payCredit => 'On credit';

  @override
  String get approvalPending => 'Waiting for approval';

  @override
  String get approvalApproved => 'Approved';

  @override
  String get approvalRejected => 'Rejected';

  @override
  String get approvalReimbursed => 'Paid back';

  @override
  String get sosTitle => 'Emergency';

  @override
  String get sosWhat => 'What happened?';

  @override
  String get eventSos => 'SOS: need help now';

  @override
  String get eventBreakdown => 'Breakdown';

  @override
  String get eventAccident => 'Accident';

  @override
  String get sosDetails => 'Details (if you can)';

  @override
  String get sosSend => 'Send alert';

  @override
  String get sosSent => 'Alert sent to the transport office.';

  @override
  String get sosSaved =>
      'No signal: the alert goes as soon as there is signal. Call the office now.';

  @override
  String get callIncharge => 'Call the transport in-charge';

  @override
  String get noIncharge =>
      'The school has not set the transport in-charge\'s number. Call the office.';

  @override
  String labelCheckIn(String trip) {
    return 'Check in · $trip';
  }

  @override
  String labelChecklist(String trip) {
    return 'Checklist · $trip';
  }

  @override
  String labelStart(String trip, String km) {
    return 'Start trip · $trip · $km km';
  }

  @override
  String labelEnd(String trip, String km) {
    return 'End trip · $trip · $km km';
  }

  @override
  String labelCancel(String trip) {
    return 'Cancel trip · $trip';
  }

  @override
  String labelStop(String trip) {
    return 'Stop trip · $trip';
  }

  @override
  String labelExpense(String type, String amount, String trip) {
    return '$type ₹$amount · $trip';
  }

  @override
  String labelEvent(String type, String trip) {
    return '$type · $trip';
  }

  @override
  String get riders => 'Riders';

  @override
  String rosterTitle(String trip) {
    return 'Riders · $trip';
  }

  @override
  String rosterSummary(int onBus, int marked, int total) {
    return '$onBus on the bus · $marked of $total marked';
  }

  @override
  String get rosterHowPickup =>
      'Tap a child as they board. Hold for absent, no-show and more.';

  @override
  String get rosterHowDrop =>
      'Tap a child as they board at school, and again as they get off at their stop. Hold for more.';

  @override
  String tabStudents(int count) {
    return 'Students · $count';
  }

  @override
  String tabStaff(int count) {
    return 'Staff · $count';
  }

  @override
  String get noStudents => 'No students on this trip.';

  @override
  String get noStaffRiders => 'No staff ride on this trip.';

  @override
  String get otherStops => 'Other stops';

  @override
  String get riderExpected => 'Not marked';

  @override
  String get riderBoarded => 'On the bus';

  @override
  String get riderAlighted => 'Got off';

  @override
  String get riderAbsent => 'Absent';

  @override
  String get riderNoShow => 'No show';

  @override
  String get riderParentPickup => 'Parent pickup';

  @override
  String get riderReturned => 'Back at school';

  @override
  String get markBoarded => 'Boarded';

  @override
  String get markBoardedAtSchool => 'Boarded at school';

  @override
  String get markDropped => 'Got off at their stop';

  @override
  String get markOffAtSchool => 'Got off at school';

  @override
  String get markReturned => 'Returned to school (nobody at the stop)';

  @override
  String get markParentPickup => 'Parent pickup';

  @override
  String get markAbsent => 'Absent';

  @override
  String get markNoShow => 'No show (not at the stop)';

  @override
  String get markClear => 'Not marked';

  @override
  String get handover => 'Handed to';

  @override
  String get handoverName => 'Name (optional)';

  @override
  String get handoverWho => 'Who';

  @override
  String get relFather => 'Father';

  @override
  String get relMother => 'Mother';

  @override
  String get relGuardian => 'Guardian';

  @override
  String get relGrandparent => 'Grandparent';

  @override
  String get relSibling => 'Brother / sister';

  @override
  String get relRelative => 'Relative';

  @override
  String get relOther => 'Other';

  @override
  String get saveDropped => 'Got off here';

  @override
  String handedTo(String who) {
    return 'Handed to $who';
  }

  @override
  String get toldBefore => 'Parents told';

  @override
  String get riderOtherBus => 'Other bus';

  @override
  String get riderNotEnrolled => 'Not enrolled';

  @override
  String get allBoarded => 'All boarded at school';

  @override
  String get allBoardedTitle => 'Who boarded at school?';

  @override
  String get allBoardedHint => 'Untick a child who did not come to the bus.';

  @override
  String boardedCount(int count) {
    return 'Boarded ($count)';
  }

  @override
  String get allOff => 'All got off at school';

  @override
  String allOffConfirm(int count) {
    return 'Mark the $count on the bus as got off at school?';
  }

  @override
  String get yesMark => 'Yes, mark them';

  @override
  String get arrived => 'Arrived';

  @override
  String arrivedAt(String time) {
    return 'Arrived $time';
  }

  @override
  String get addRider => 'Add a rider';

  @override
  String get fromOtherBus => 'From another bus';

  @override
  String get notEnrolled => 'Not enrolled for the bus';

  @override
  String get searchHint => 'Name or admission no.';

  @override
  String get search => 'Search';

  @override
  String get typeTwoLetters => 'Type 2 letters or more.';

  @override
  String get searchNeedsSignal =>
      'Searching needs signal. Try again when you have it.';

  @override
  String get noStudentFound => 'No student found.';

  @override
  String onTrip(String trip, String vehicle) {
    return 'On $trip · $vehicle';
  }

  @override
  String get theirStop => 'Their stop';

  @override
  String get chooseStop => 'Choose their stop.';

  @override
  String get whyRides => 'Why do they ride this bus?';

  @override
  String get chooseWhy => 'Choose why.';

  @override
  String get writeWhy => 'Write why.';

  @override
  String get onBusNow => 'On the bus now';

  @override
  String get saveRider => 'Add rider';

  @override
  String get riderAdded => 'Added. It goes to the office when there is signal.';

  @override
  String get changeStudent => 'Change';

  @override
  String get xrOwnBusBreakdown => 'Own bus broke down';

  @override
  String get xrMissedOwnBus => 'Missed own bus';

  @override
  String get xrParentRequest => 'Parents asked';

  @override
  String get xrSchoolEvent => 'School event';

  @override
  String get xrEmergency => 'Emergency';

  @override
  String get xrOther => 'Other';

  @override
  String stillOnBusNames(String names) {
    return 'Still marked on the bus: $names. Mark them in Riders first.';
  }

  @override
  String labelMark(String what, String who, String trip) {
    return '$what · $who · $trip';
  }

  @override
  String labelMarkMany(String what, int count, String trip) {
    return '$what · $count riders · $trip';
  }

  @override
  String labelArrive(String stop, String trip) {
    return 'Arrived · $stop · $trip';
  }

  @override
  String labelAddRider(String who, String trip) {
    return 'Add rider · $who · $trip';
  }

  @override
  String get navRecords => 'My work';

  @override
  String get recordsTitle => 'My work';

  @override
  String recordsAsOf(String time) {
    return 'No signal: as of $time.';
  }

  @override
  String get recordsNever => 'No signal yet: this fills in once there is.';

  @override
  String waitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waiting for the office',
      one: '1 waiting for the office',
    );
    return '$_temp0';
  }

  @override
  String get nothingYet => 'Nothing yet';

  @override
  String get openProblems => 'Not accepted';

  @override
  String get send => 'Send';

  @override
  String get change => 'Change';

  @override
  String get fromLabel => 'From';

  @override
  String get toLabel => 'To';

  @override
  String get dateLabel => 'Date';

  @override
  String get vehicleLabel => 'Vehicle';

  @override
  String get chooseVehicle => 'Choose the vehicle.';

  @override
  String officeSays(String text) {
    return 'Office: $text';
  }

  @override
  String get toBeforeFrom => 'The last day is before the first.';

  @override
  String get withdraw => 'Withdraw';

  @override
  String get leaveTitle => 'Leave';

  @override
  String get applyLeave => 'Apply for leave';

  @override
  String get halfDay => 'Half day';

  @override
  String get halfDayOneDay => 'A half day is one day.';

  @override
  String get leaveType => 'Kind of leave';

  @override
  String get chooseLeaveType => 'Choose the kind of leave.';

  @override
  String get leaveReason => 'Why';

  @override
  String get leaveCasual => 'Casual';

  @override
  String get leaveSick => 'Sick';

  @override
  String get leaveEarned => 'Earned';

  @override
  String get leaveEmergency => 'Emergency';

  @override
  String get leaveOther => 'Other';

  @override
  String leaveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get leaveApplied => 'Applied. The office decides; you see it here.';

  @override
  String get withdrawLeave => 'Withdraw this leave?';

  @override
  String get noLeave => 'No leave yet.';

  @override
  String get stApplied => 'Waiting for the office';

  @override
  String get stApproved => 'Approved';

  @override
  String get stRejected => 'Rejected';

  @override
  String get stWithdrawn => 'Withdrawn';

  @override
  String get stClosed => 'Closed';

  @override
  String labelLeave(String from, String to) {
    return 'Leave $from – $to';
  }

  @override
  String labelLeaveCancel(String from) {
    return 'Withdraw leave $from';
  }

  @override
  String get fuelTitle => 'Fuel';

  @override
  String get addFuel => 'Add fuel';

  @override
  String get litres => 'Litres';

  @override
  String get rateLabel => 'Rate per litre (₹)';

  @override
  String get fuelAmount => 'Amount paid (₹)';

  @override
  String amountMismatch(String expected) {
    return 'Litres × rate is $expected. Check the amount.';
  }

  @override
  String get litresInvalid => 'Enter the litres.';

  @override
  String get fuelStation => 'Fuel station';

  @override
  String get fullTank => 'Filled the tank full';

  @override
  String get payFuelCard => 'Fuel card';

  @override
  String get fuelSaved => 'Saved. The office checks it.';

  @override
  String get noFuel => 'No fuel entries yet.';

  @override
  String get vfPending => 'Waiting for the office\'s check';

  @override
  String get vfVerified => 'Checked';

  @override
  String get vfRejected => 'Rejected';

  @override
  String labelFuel(String litres, String vehicle) {
    return 'Fuel $litres L · $vehicle';
  }

  @override
  String get serviceTitle => 'Vehicle service';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get recordService => 'Record a service';

  @override
  String get serviceKind => 'Kind';

  @override
  String get svcPeriodic => 'Periodic service';

  @override
  String get svcRepair => 'Repair';

  @override
  String get svcTyre => 'Tyre';

  @override
  String get svcBattery => 'Battery';

  @override
  String get svcAccident => 'Accident';

  @override
  String get svcOther => 'Other';

  @override
  String get serviceDate => 'Done on';

  @override
  String get workshop => 'Workshop';

  @override
  String get nextDueDate => 'Next service on';

  @override
  String get nextDueKm => 'Next service at (km)';

  @override
  String get downtimeDays => 'Days off the road';

  @override
  String get problemPhoto => 'Photo';

  @override
  String get serviceAmount => 'Amount (₹)';

  @override
  String get ssReported => 'Reported';

  @override
  String get ssInWorkshop => 'In the workshop';

  @override
  String get ssCompleted => 'Done';

  @override
  String get ssCancelled => 'Cancelled';

  @override
  String get toWorkshop => 'In the workshop';

  @override
  String readyBy(String date) {
    return 'Ready by $date';
  }

  @override
  String get expectedReady => 'Ready by';

  @override
  String get markDone => 'Done';

  @override
  String get cancelIt => 'Cancel it';

  @override
  String get serviceSaved => 'Saved. The office checks it.';

  @override
  String get noServices => 'Nothing reported yet.';

  @override
  String get followUp => 'Follow up';

  @override
  String labelServiceReport(String vehicle) {
    return 'Problem · $vehicle';
  }

  @override
  String labelServiceRecord(String vehicle) {
    return 'Service · $vehicle';
  }

  @override
  String labelServiceUpdate(String what, String vehicle) {
    return '$what · $vehicle';
  }

  @override
  String get vcTitle => 'Alternate vehicle';

  @override
  String get askVehicle => 'Ask for another vehicle';

  @override
  String get vcVehicle => 'Which bus is off the road?';

  @override
  String get vcTrips => 'Which trips (none chosen: all)';

  @override
  String get vcReason => 'Why';

  @override
  String get vcrService => 'Service';

  @override
  String get vcrBreakdown => 'Breakdown';

  @override
  String get vcrAccident => 'Accident';

  @override
  String get vcrDocExpired => 'Papers expired';

  @override
  String get vcrNoDriver => 'No driver';

  @override
  String get vcrOther => 'Other';

  @override
  String vcRuns(String vehicle) {
    return '$vehicle runs instead';
  }

  @override
  String vcTripsChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips changed',
      one: '1 trip changed',
    );
    return '$_temp0';
  }

  @override
  String get noVehicleChanges => 'No requests yet.';

  @override
  String get vcSaved => 'Sent to the office.';

  @override
  String get vcTooLong => 'At most 31 days at a time.';

  @override
  String get withdrawRequest => 'Withdraw this request?';

  @override
  String labelVehicleChange(String vehicle, String from) {
    return 'Alternate for $vehicle · $from';
  }

  @override
  String labelVehicleChangeCancel(String vehicle) {
    return 'Withdraw request · $vehicle';
  }

  @override
  String get monthTitle => 'My month';

  @override
  String kmDriven(String km) {
    return '$km km driven';
  }

  @override
  String tripsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips done',
      one: '1 trip done',
    );
    return '$_temp0';
  }

  @override
  String get kmByMonth => 'By month';

  @override
  String get monthTrips => 'Trips';

  @override
  String get myExpenses => 'My expenses';

  @override
  String get myDocuments => 'My documents';

  @override
  String docExpires(String date, int days) {
    return 'Expires $date · $days days left';
  }

  @override
  String docExpired(String date) {
    return 'Expired on $date';
  }

  @override
  String get historyOffline => 'No signal: showing the copy kept before.';

  @override
  String get historyNone => 'This needs signal the first time.';

  @override
  String get noTripsMonth => 'No trips this month.';

  @override
  String get docPsvBadge => 'PSV badge';

  @override
  String get docLicence => 'Driving licence';

  @override
  String get docMedical => 'Medical fitness';

  @override
  String get docPolice => 'Police verification';

  @override
  String get docIdProof => 'ID proof';

  @override
  String get docTraining => 'Training';

  @override
  String get docOther => 'Document';

  @override
  String alternateToday(String vehicle, String usual) {
    return 'Alternate vehicle today: $vehicle runs instead of $usual';
  }

  @override
  String gpsNoticeTitle(String bus) {
    return 'Following bus $bus';
  }

  @override
  String get gpsNoticeText =>
      'Parents and the office see where the bus is until the trip ends.';

  @override
  String get gpsOn => 'Sharing the bus\'s position';

  @override
  String get gpsLocationOff =>
      'Location is off: parents and the office cannot see the bus.';

  @override
  String get gpsNotAllowed =>
      'The app may not use the location: parents and the office cannot see the bus.';

  @override
  String get gpsTurnOn => 'Turn on';

  @override
  String get gpsAllow => 'Allow';

  @override
  String get noticeLeaveApproved => 'Leave approved';

  @override
  String get noticeLeaveRejected => 'Leave not approved';

  @override
  String get noticeFuelRejected => 'Fuel entry not accepted';

  @override
  String get noticeServiceRejected => 'Service record not accepted';

  @override
  String get noticeVehicleApproved => 'Alternate vehicle approved';

  @override
  String get noticeVehicleRejected => 'Alternate vehicle not approved';

  @override
  String get noticeExpenseApproved => 'Expense approved';

  @override
  String get noticeExpenseRejected => 'Expense not approved';

  @override
  String get noticeExpensePaid => 'Expense paid back';

  @override
  String noticeRunsInstead(String bus, String usual) {
    return '$bus runs instead of $usual.';
  }

  @override
  String noticeTripVehicle(String trip) {
    return 'Another bus for $trip';
  }

  @override
  String noticeTripCancelled(String trip) {
    return 'Trip $trip cancelled';
  }

  @override
  String get language => 'Language';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateNone => 'You have the latest version.';

  @override
  String get updateTitle => 'New version';

  @override
  String updateReady(String version) {
    return 'Version $version is ready to install.';
  }

  @override
  String updateDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateLater => 'Later';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateFailed => 'The update could not be installed.';

  @override
  String get stTakenBack => 'Taken back by the office';

  @override
  String get noticeLeaveTakenBack => 'Leave taken back by the office';
}
