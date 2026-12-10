import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ta'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'FIT Transport Crew'**
  String get appName;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For school bus drivers, attenders and conductors'**
  String get loginSubtitle;

  /// No description provided for @mobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileLabel;

  /// No description provided for @mobileHint.
  ///
  /// In en, this message translates to:
  /// **'10-digit mobile number'**
  String get mobileHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInWithOtp.
  ///
  /// In en, this message translates to:
  /// **'Sign in with an OTP'**
  String get signInWithOtp;

  /// No description provided for @signInWithPassword.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your password'**
  String get signInWithPassword;

  /// No description provided for @mobileInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter your 10-digit mobile number.'**
  String get mobileInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get passwordRequired;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with an OTP'**
  String get otpTitle;

  /// No description provided for @otpWhy.
  ///
  /// In en, this message translates to:
  /// **'An OTP is sent by SMS to the mobile number the transport office has for you.'**
  String get otpWhy;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtp;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit OTP sent to {mobile}.'**
  String otpSentTo(String mobile);

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Send again in {seconds} s'**
  String resendIn(int seconds);

  /// No description provided for @resend.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get resend;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @otpNotFound.
  ///
  /// In en, this message translates to:
  /// **'This mobile number is not registered for the crew app. Ask the transport office.'**
  String get otpNotFound;

  /// No description provided for @otpWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait {seconds} seconds before asking again.'**
  String otpWait(int seconds);

  /// No description provided for @otpLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many OTPs this hour. Try again later, or sign in with your password.'**
  String get otpLimit;

  /// No description provided for @otpNotSet.
  ///
  /// In en, this message translates to:
  /// **'SMS is not set up yet. Sign in with your password, or ask the transport office.'**
  String get otpNotSet;

  /// No description provided for @otpFailed.
  ///
  /// In en, this message translates to:
  /// **'The SMS could not be sent. Try again.'**
  String get otpFailed;

  /// No description provided for @setPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your password'**
  String get setPasswordTitle;

  /// No description provided for @setPasswordWhy.
  ///
  /// In en, this message translates to:
  /// **'Choose a password only you know. You will sign in with your mobile number and this password.'**
  String get setPasswordWhy;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Type the new password again'**
  String get confirmPassword;

  /// No description provided for @passwordRule.
  ///
  /// In en, this message translates to:
  /// **'6 or more letters or digits.'**
  String get passwordRule;

  /// No description provided for @passwordsDiffer.
  ///
  /// In en, this message translates to:
  /// **'The two passwords are not the same.'**
  String get passwordsDiffer;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password saved.'**
  String get passwordSaved;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get lockTitle;

  /// No description provided for @lockUseFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint'**
  String get lockUseFingerprint;

  /// No description provided for @lockFingerprintReason.
  ///
  /// In en, this message translates to:
  /// **'Open FIT Transport Crew'**
  String get lockFingerprintReason;

  /// No description provided for @lockWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN.'**
  String get lockWrongPin;

  /// No description provided for @lockForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN? Sign out'**
  String get lockForgot;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'My trips'**
  String get homeTitle;

  /// No description provided for @noTrips.
  ///
  /// In en, this message translates to:
  /// **'No trips for you on this day.'**
  String get noTrips;

  /// No description provided for @noTripsWhy.
  ///
  /// In en, this message translates to:
  /// **'Your trips appear here once the office has made them (at 9 PM the evening before).'**
  String get noTripsWhy;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'No signal. Showing the trips saved at {time}.'**
  String offlineBanner(String time);

  /// No description provided for @offlineNever.
  ///
  /// In en, this message translates to:
  /// **'No signal, and no trips are saved on this phone yet.'**
  String get offlineNever;

  /// No description provided for @updatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String updatedAt(String time);

  /// No description provided for @waitingItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item waiting to send} other{{count} items waiting to send}}'**
  String waitingItems(int count);

  /// No description provided for @pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickup;

  /// No description provided for @drop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get drop;

  /// No description provided for @statusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get statusScheduled;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get statusInProgress;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusAborted.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get statusAborted;

  /// No description provided for @roleDriver.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get roleDriver;

  /// No description provided for @roleAttender.
  ///
  /// In en, this message translates to:
  /// **'Attender'**
  String get roleAttender;

  /// No description provided for @roleConductor.
  ///
  /// In en, this message translates to:
  /// **'Conductor'**
  String get roleConductor;

  /// No description provided for @roleSupervisor.
  ///
  /// In en, this message translates to:
  /// **'Supervisor'**
  String get roleSupervisor;

  /// No description provided for @studentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 student} other{{count} students}}'**
  String studentsCount(int count);

  /// No description provided for @staffCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 staff} other{{count} staff}}'**
  String staffCount(int count);

  /// No description provided for @replacementOf.
  ///
  /// In en, this message translates to:
  /// **'Replacement trip: {vehicle} broke down or was changed'**
  String replacementOf(String vehicle);

  /// No description provided for @cancelledBecause.
  ///
  /// In en, this message translates to:
  /// **'Cancelled: {reason}'**
  String cancelledBecause(String reason);

  /// No description provided for @stops.
  ///
  /// In en, this message translates to:
  /// **'Stops'**
  String get stops;

  /// No description provided for @crew.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get crew;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @expectedAtStop.
  ///
  /// In en, this message translates to:
  /// **'{count} expected'**
  String expectedAtStop(int count);

  /// No description provided for @navTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get navTrips;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLock;

  /// No description provided for @appLockWhy.
  ///
  /// In en, this message translates to:
  /// **'Ask for a PIN when the app opens'**
  String get appLockWhy;

  /// No description provided for @setPin.
  ///
  /// In en, this message translates to:
  /// **'Choose a 4-digit PIN'**
  String get setPin;

  /// No description provided for @confirmPin.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get confirmPin;

  /// No description provided for @pinsDiffer.
  ///
  /// In en, this message translates to:
  /// **'The PINs are not the same. Start again.'**
  String get pinsDiffer;

  /// No description provided for @useFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint too'**
  String get useFingerprint;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @waitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get waitingTitle;

  /// No description provided for @nothingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting: the office has everything.'**
  String get nothingWaiting;

  /// No description provided for @sendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get sendNow;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get retry;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get discard;

  /// No description provided for @refused.
  ///
  /// In en, this message translates to:
  /// **'Not accepted: {reason}'**
  String refused(String reason);

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out of FIT Transport Crew?'**
  String get signOutConfirm;

  /// No description provided for @signOutLoses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item not sent yet will be lost.} other{{count} items not sent yet will be lost.}}'**
  String signOutLoses(int count);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'You were signed out. Please sign in again.'**
  String get sessionEnded;

  /// No description provided for @maintenance.
  ///
  /// In en, this message translates to:
  /// **'The app is being updated. Please try again in a few minutes.'**
  String get maintenance;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Try again when you have signal.'**
  String get noInternet;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @pullToRefresh.
  ///
  /// In en, this message translates to:
  /// **'Pull down to refresh'**
  String get pullToRefresh;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkIn;

  /// No description provided for @checkedInAt.
  ///
  /// In en, this message translates to:
  /// **'Checked in at {time}'**
  String checkedInAt(String time);

  /// No description provided for @preTripChecklist.
  ///
  /// In en, this message translates to:
  /// **'Pre-trip checklist'**
  String get preTripChecklist;

  /// No description provided for @postTripChecklist.
  ///
  /// In en, this message translates to:
  /// **'Post-trip checks'**
  String get postTripChecklist;

  /// No description provided for @checklistProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} answered'**
  String checklistProgress(int done, int total);

  /// No description provided for @checklistAllOk.
  ///
  /// In en, this message translates to:
  /// **'All checks done'**
  String get checklistAllOk;

  /// No description provided for @checklistBlocks.
  ///
  /// In en, this message translates to:
  /// **'Not OK: {items}. The trip cannot start. Call the transport office.'**
  String checklistBlocks(String items);

  /// No description provided for @startTrip.
  ///
  /// In en, this message translates to:
  /// **'Start trip'**
  String get startTrip;

  /// No description provided for @startFrom.
  ///
  /// In en, this message translates to:
  /// **'Can be started from {time}'**
  String startFrom(String time);

  /// No description provided for @notToday.
  ///
  /// In en, this message translates to:
  /// **'This trip is on {date}.'**
  String notToday(String date);

  /// No description provided for @endTrip.
  ///
  /// In en, this message translates to:
  /// **'End trip'**
  String get endTrip;

  /// No description provided for @cancelTrip.
  ///
  /// In en, this message translates to:
  /// **'Cancel trip'**
  String get cancelTrip;

  /// No description provided for @stopTrip.
  ///
  /// In en, this message translates to:
  /// **'Stop trip'**
  String get stopTrip;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @sos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sos;

  /// No description provided for @driverOnly.
  ///
  /// In en, this message translates to:
  /// **'The driver starts and ends this trip.'**
  String get driverOnly;

  /// No description provided for @startedAt.
  ///
  /// In en, this message translates to:
  /// **'Started {time} at {km} km'**
  String startedAt(String time, String km);

  /// No description provided for @endedAt.
  ///
  /// In en, this message translates to:
  /// **'Ended {time} at {km} km'**
  String endedAt(String time, String km);

  /// No description provided for @kmRun.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String kmRun(String km);

  /// No description provided for @waitingToSend.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get waitingToSend;

  /// No description provided for @notAccepted.
  ///
  /// In en, this message translates to:
  /// **'Not accepted: {reason}'**
  String notAccepted(String reason);

  /// No description provided for @fixIt.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get fixIt;

  /// No description provided for @tripExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get tripExpenses;

  /// No description provided for @stoppedBecause.
  ///
  /// In en, this message translates to:
  /// **'Stopped: {reason}'**
  String stoppedBecause(String reason);

  /// No description provided for @checklistBefore.
  ///
  /// In en, this message translates to:
  /// **'Before the trip'**
  String get checklistBefore;

  /// No description provided for @answerOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get answerOk;

  /// No description provided for @answerFail.
  ///
  /// In en, this message translates to:
  /// **'Not OK'**
  String get answerFail;

  /// No description provided for @answerNa.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get answerNa;

  /// No description provided for @mustCheck.
  ///
  /// In en, this message translates to:
  /// **'Must be checked'**
  String get mustCheck;

  /// No description provided for @whatIsWrong.
  ///
  /// In en, this message translates to:
  /// **'What is wrong?'**
  String get whatIsWrong;

  /// No description provided for @writeWhatIsWrong.
  ///
  /// In en, this message translates to:
  /// **'Write what is wrong.'**
  String get writeWhatIsWrong;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @retakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take again'**
  String get retakePhoto;

  /// No description provided for @photoNeeded.
  ///
  /// In en, this message translates to:
  /// **'Take a photo.'**
  String get photoNeeded;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be taken. Try again.'**
  String get photoFailed;

  /// No description provided for @saveChecklist.
  ///
  /// In en, this message translates to:
  /// **'Save checklist'**
  String get saveChecklist;

  /// No description provided for @answerMarked.
  ///
  /// In en, this message translates to:
  /// **'Answer every item marked *.'**
  String get answerMarked;

  /// No description provided for @checklistSaved.
  ///
  /// In en, this message translates to:
  /// **'Checklist saved.'**
  String get checklistSaved;

  /// No description provided for @noChecklist.
  ///
  /// In en, this message translates to:
  /// **'The school has no checks for this part of the trip.'**
  String get noChecklist;

  /// No description provided for @startTitle.
  ///
  /// In en, this message translates to:
  /// **'Start the trip'**
  String get startTitle;

  /// No description provided for @odometerLabel.
  ///
  /// In en, this message translates to:
  /// **'Odometer reading (km)'**
  String get odometerLabel;

  /// No description provided for @lastReading.
  ///
  /// In en, this message translates to:
  /// **'Last reading of {vehicle}: {km} km'**
  String lastReading(String vehicle, String km);

  /// No description provided for @odometerMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter the odometer reading.'**
  String get odometerMissing;

  /// No description provided for @odometerBelowLast.
  ///
  /// In en, this message translates to:
  /// **'This is below {km} km, the bus\'s last reading. Check the meter.'**
  String odometerBelowLast(String km);

  /// No description provided for @odometerBelowStart.
  ///
  /// In en, this message translates to:
  /// **'This is below the start reading ({km} km).'**
  String odometerBelowStart(String km);

  /// No description provided for @odometerTooFar.
  ///
  /// In en, this message translates to:
  /// **'{km} km in one trip is more than the limit of {max} km. Check the meter.'**
  String odometerTooFar(String km, String max);

  /// No description provided for @meterPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of the meter'**
  String get meterPhoto;

  /// No description provided for @meterPhotoNeeded.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of the meter.'**
  String get meterPhotoNeeded;

  /// No description provided for @tooEarly.
  ///
  /// In en, this message translates to:
  /// **'This trip can be started from {time}.'**
  String tooEarly(String time);

  /// No description provided for @tripStarted.
  ///
  /// In en, this message translates to:
  /// **'Trip started.'**
  String get tripStarted;

  /// No description provided for @savedWillSend.
  ///
  /// In en, this message translates to:
  /// **'Saved on the phone. It goes to the office when there is signal.'**
  String get savedWillSend;

  /// No description provided for @endTitle.
  ///
  /// In en, this message translates to:
  /// **'End the trip'**
  String get endTitle;

  /// No description provided for @thisTripKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km this trip'**
  String thisTripKm(String km);

  /// No description provided for @beforeYouEnd.
  ///
  /// In en, this message translates to:
  /// **'Before you end'**
  String get beforeYouEnd;

  /// No description provided for @stillOnBus.
  ///
  /// In en, this message translates to:
  /// **'{what}: {names}'**
  String stillOnBus(String what, String names);

  /// No description provided for @closeCheckOffline.
  ///
  /// In en, this message translates to:
  /// **'No signal now: who is still marked on the bus is checked when this is sent.'**
  String get closeCheckOffline;

  /// No description provided for @nobodyOnBus.
  ///
  /// In en, this message translates to:
  /// **'Nobody is marked on the bus.'**
  String get nobodyOnBus;

  /// No description provided for @postChecksNeeded.
  ///
  /// In en, this message translates to:
  /// **'Answer the post-trip checks.'**
  String get postChecksNeeded;

  /// No description provided for @tripEnded.
  ///
  /// In en, this message translates to:
  /// **'Trip ended.'**
  String get tripEnded;

  /// No description provided for @cancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this trip'**
  String get cancelTitle;

  /// No description provided for @cancelWhy.
  ///
  /// In en, this message translates to:
  /// **'The trip has not started. The office and the parents see it as cancelled.'**
  String get cancelWhy;

  /// No description provided for @stopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop this trip'**
  String get stopTitle;

  /// No description provided for @stopWhy.
  ///
  /// In en, this message translates to:
  /// **'The trip has started and cannot go on (a breakdown, an accident). Make sure every child is safe and call the transport office.'**
  String get stopWhy;

  /// No description provided for @reasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reasonLabel;

  /// No description provided for @chooseReason.
  ///
  /// In en, this message translates to:
  /// **'Choose the reason.'**
  String get chooseReason;

  /// No description provided for @whatHappened.
  ///
  /// In en, this message translates to:
  /// **'What happened'**
  String get whatHappened;

  /// No description provided for @writeWhatHappened.
  ///
  /// In en, this message translates to:
  /// **'Write what happened.'**
  String get writeWhatHappened;

  /// No description provided for @tripCancelled.
  ///
  /// In en, this message translates to:
  /// **'Trip cancelled.'**
  String get tripCancelled;

  /// No description provided for @tripStopped.
  ///
  /// In en, this message translates to:
  /// **'Trip stopped.'**
  String get tripStopped;

  /// No description provided for @reasonBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Breakdown'**
  String get reasonBreakdown;

  /// No description provided for @reasonAccident.
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get reasonAccident;

  /// No description provided for @reasonNoDriver.
  ///
  /// In en, this message translates to:
  /// **'No driver'**
  String get reasonNoDriver;

  /// No description provided for @reasonHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get reasonHoliday;

  /// No description provided for @reasonWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get reasonWeather;

  /// No description provided for @reasonRoadBlock.
  ///
  /// In en, this message translates to:
  /// **'Road blocked'**
  String get reasonRoadBlock;

  /// No description provided for @reasonStrike.
  ///
  /// In en, this message translates to:
  /// **'Strike'**
  String get reasonStrike;

  /// No description provided for @reasonVehicleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Vehicle not available'**
  String get reasonVehicleUnavailable;

  /// No description provided for @reasonMedical.
  ///
  /// In en, this message translates to:
  /// **'Medical'**
  String get reasonMedical;

  /// No description provided for @reasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reasonOther;

  /// No description provided for @expenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get expenseTitle;

  /// No description provided for @expenseFor.
  ///
  /// In en, this message translates to:
  /// **'What for'**
  String get expenseFor;

  /// No description provided for @chooseExpenseType.
  ///
  /// In en, this message translates to:
  /// **'Choose what the expense is for.'**
  String get chooseExpenseType;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get amountLabel;

  /// No description provided for @amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount (up to ₹1,00,000).'**
  String get amountInvalid;

  /// No description provided for @paidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get paidBy;

  /// No description provided for @billNo.
  ///
  /// In en, this message translates to:
  /// **'Bill number (if any)'**
  String get billNo;

  /// No description provided for @billPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of the bill'**
  String get billPhoto;

  /// No description provided for @remarksLabel.
  ///
  /// In en, this message translates to:
  /// **'Remarks'**
  String get remarksLabel;

  /// No description provided for @otherNeedsRemarks.
  ///
  /// In en, this message translates to:
  /// **'Write what it was for.'**
  String get otherNeedsRemarks;

  /// No description provided for @saveExpense.
  ///
  /// In en, this message translates to:
  /// **'Save expense'**
  String get saveExpense;

  /// No description provided for @expenseSaved.
  ///
  /// In en, this message translates to:
  /// **'Expense saved.'**
  String get expenseSaved;

  /// No description provided for @expenseToll.
  ///
  /// In en, this message translates to:
  /// **'Toll'**
  String get expenseToll;

  /// No description provided for @expenseParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get expenseParking;

  /// No description provided for @expensePuncture.
  ///
  /// In en, this message translates to:
  /// **'Puncture'**
  String get expensePuncture;

  /// No description provided for @expenseWash.
  ///
  /// In en, this message translates to:
  /// **'Wash'**
  String get expenseWash;

  /// No description provided for @expenseMinorRepair.
  ///
  /// In en, this message translates to:
  /// **'Small repair'**
  String get expenseMinorRepair;

  /// No description provided for @expenseFoodAllowance.
  ///
  /// In en, this message translates to:
  /// **'Food allowance'**
  String get expenseFoodAllowance;

  /// No description provided for @expensePoliceChallan.
  ///
  /// In en, this message translates to:
  /// **'Police fine'**
  String get expensePoliceChallan;

  /// No description provided for @expenseOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expenseOther;

  /// No description provided for @payCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// No description provided for @payFastag.
  ///
  /// In en, this message translates to:
  /// **'FASTag'**
  String get payFastag;

  /// No description provided for @payUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get payUpi;

  /// No description provided for @payCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get payCard;

  /// No description provided for @payCredit.
  ///
  /// In en, this message translates to:
  /// **'On credit'**
  String get payCredit;

  /// No description provided for @approvalPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get approvalPending;

  /// No description provided for @approvalApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approvalApproved;

  /// No description provided for @approvalRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get approvalRejected;

  /// No description provided for @approvalReimbursed.
  ///
  /// In en, this message translates to:
  /// **'Paid back'**
  String get approvalReimbursed;

  /// No description provided for @sosTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get sosTitle;

  /// No description provided for @sosWhat.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get sosWhat;

  /// No description provided for @eventSos.
  ///
  /// In en, this message translates to:
  /// **'SOS: need help now'**
  String get eventSos;

  /// No description provided for @eventBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Breakdown'**
  String get eventBreakdown;

  /// No description provided for @eventAccident.
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get eventAccident;

  /// No description provided for @sosDetails.
  ///
  /// In en, this message translates to:
  /// **'Details (if you can)'**
  String get sosDetails;

  /// No description provided for @sosSend.
  ///
  /// In en, this message translates to:
  /// **'Send alert'**
  String get sosSend;

  /// No description provided for @sosSent.
  ///
  /// In en, this message translates to:
  /// **'Alert sent to the transport office.'**
  String get sosSent;

  /// No description provided for @sosSaved.
  ///
  /// In en, this message translates to:
  /// **'No signal: the alert goes as soon as there is signal. Call the office now.'**
  String get sosSaved;

  /// No description provided for @callIncharge.
  ///
  /// In en, this message translates to:
  /// **'Call the transport in-charge'**
  String get callIncharge;

  /// No description provided for @noIncharge.
  ///
  /// In en, this message translates to:
  /// **'The school has not set the transport in-charge\'s number. Call the office.'**
  String get noIncharge;

  /// No description provided for @labelCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in · {trip}'**
  String labelCheckIn(String trip);

  /// No description provided for @labelChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist · {trip}'**
  String labelChecklist(String trip);

  /// No description provided for @labelStart.
  ///
  /// In en, this message translates to:
  /// **'Start trip · {trip} · {km} km'**
  String labelStart(String trip, String km);

  /// No description provided for @labelEnd.
  ///
  /// In en, this message translates to:
  /// **'End trip · {trip} · {km} km'**
  String labelEnd(String trip, String km);

  /// No description provided for @labelCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel trip · {trip}'**
  String labelCancel(String trip);

  /// No description provided for @labelStop.
  ///
  /// In en, this message translates to:
  /// **'Stop trip · {trip}'**
  String labelStop(String trip);

  /// No description provided for @labelExpense.
  ///
  /// In en, this message translates to:
  /// **'{type} ₹{amount} · {trip}'**
  String labelExpense(String type, String amount, String trip);

  /// No description provided for @labelEvent.
  ///
  /// In en, this message translates to:
  /// **'{type} · {trip}'**
  String labelEvent(String type, String trip);

  /// No description provided for @riders.
  ///
  /// In en, this message translates to:
  /// **'Riders'**
  String get riders;

  /// No description provided for @rosterTitle.
  ///
  /// In en, this message translates to:
  /// **'Riders · {trip}'**
  String rosterTitle(String trip);

  /// No description provided for @rosterSummary.
  ///
  /// In en, this message translates to:
  /// **'{onBus} on the bus · {marked} of {total} marked'**
  String rosterSummary(int onBus, int marked, int total);

  /// No description provided for @rosterHowPickup.
  ///
  /// In en, this message translates to:
  /// **'Tap a child as they board. Hold for absent, no-show and more.'**
  String get rosterHowPickup;

  /// No description provided for @rosterHowDrop.
  ///
  /// In en, this message translates to:
  /// **'Tap a child as they board at school, and again as they get off at their stop. Hold for more.'**
  String get rosterHowDrop;

  /// No description provided for @tabStudents.
  ///
  /// In en, this message translates to:
  /// **'Students · {count}'**
  String tabStudents(int count);

  /// No description provided for @tabStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff · {count}'**
  String tabStaff(int count);

  /// No description provided for @noStudents.
  ///
  /// In en, this message translates to:
  /// **'No students on this trip.'**
  String get noStudents;

  /// No description provided for @noStaffRiders.
  ///
  /// In en, this message translates to:
  /// **'No staff ride on this trip.'**
  String get noStaffRiders;

  /// No description provided for @otherStops.
  ///
  /// In en, this message translates to:
  /// **'Other stops'**
  String get otherStops;

  /// No description provided for @riderExpected.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get riderExpected;

  /// No description provided for @riderBoarded.
  ///
  /// In en, this message translates to:
  /// **'On the bus'**
  String get riderBoarded;

  /// No description provided for @riderAlighted.
  ///
  /// In en, this message translates to:
  /// **'Got off'**
  String get riderAlighted;

  /// No description provided for @riderAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get riderAbsent;

  /// No description provided for @riderNoShow.
  ///
  /// In en, this message translates to:
  /// **'No show'**
  String get riderNoShow;

  /// No description provided for @riderParentPickup.
  ///
  /// In en, this message translates to:
  /// **'Parent pickup'**
  String get riderParentPickup;

  /// No description provided for @riderReturned.
  ///
  /// In en, this message translates to:
  /// **'Back at school'**
  String get riderReturned;

  /// No description provided for @markBoarded.
  ///
  /// In en, this message translates to:
  /// **'Boarded'**
  String get markBoarded;

  /// No description provided for @markBoardedAtSchool.
  ///
  /// In en, this message translates to:
  /// **'Boarded at school'**
  String get markBoardedAtSchool;

  /// No description provided for @markDropped.
  ///
  /// In en, this message translates to:
  /// **'Got off at their stop'**
  String get markDropped;

  /// No description provided for @markOffAtSchool.
  ///
  /// In en, this message translates to:
  /// **'Got off at school'**
  String get markOffAtSchool;

  /// No description provided for @markReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned to school (nobody at the stop)'**
  String get markReturned;

  /// No description provided for @markParentPickup.
  ///
  /// In en, this message translates to:
  /// **'Parent pickup'**
  String get markParentPickup;

  /// No description provided for @markAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get markAbsent;

  /// No description provided for @markNoShow.
  ///
  /// In en, this message translates to:
  /// **'No show (not at the stop)'**
  String get markNoShow;

  /// No description provided for @markClear.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get markClear;

  /// No description provided for @handover.
  ///
  /// In en, this message translates to:
  /// **'Handed to'**
  String get handover;

  /// No description provided for @handoverName.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get handoverName;

  /// No description provided for @handoverWho.
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get handoverWho;

  /// No description provided for @relFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get relFather;

  /// No description provided for @relMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get relMother;

  /// No description provided for @relGuardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian'**
  String get relGuardian;

  /// No description provided for @relGrandparent.
  ///
  /// In en, this message translates to:
  /// **'Grandparent'**
  String get relGrandparent;

  /// No description provided for @relSibling.
  ///
  /// In en, this message translates to:
  /// **'Brother / sister'**
  String get relSibling;

  /// No description provided for @relRelative.
  ///
  /// In en, this message translates to:
  /// **'Relative'**
  String get relRelative;

  /// No description provided for @relOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get relOther;

  /// No description provided for @saveDropped.
  ///
  /// In en, this message translates to:
  /// **'Got off here'**
  String get saveDropped;

  /// No description provided for @handedTo.
  ///
  /// In en, this message translates to:
  /// **'Handed to {who}'**
  String handedTo(String who);

  /// No description provided for @toldBefore.
  ///
  /// In en, this message translates to:
  /// **'Parents told'**
  String get toldBefore;

  /// No description provided for @riderOtherBus.
  ///
  /// In en, this message translates to:
  /// **'Other bus'**
  String get riderOtherBus;

  /// No description provided for @riderNotEnrolled.
  ///
  /// In en, this message translates to:
  /// **'Not enrolled'**
  String get riderNotEnrolled;

  /// No description provided for @allBoarded.
  ///
  /// In en, this message translates to:
  /// **'All boarded at school'**
  String get allBoarded;

  /// No description provided for @allBoardedTitle.
  ///
  /// In en, this message translates to:
  /// **'Who boarded at school?'**
  String get allBoardedTitle;

  /// No description provided for @allBoardedHint.
  ///
  /// In en, this message translates to:
  /// **'Untick a child who did not come to the bus.'**
  String get allBoardedHint;

  /// No description provided for @boardedCount.
  ///
  /// In en, this message translates to:
  /// **'Boarded ({count})'**
  String boardedCount(int count);

  /// No description provided for @allOff.
  ///
  /// In en, this message translates to:
  /// **'All got off at school'**
  String get allOff;

  /// No description provided for @allOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark the {count} on the bus as got off at school?'**
  String allOffConfirm(int count);

  /// No description provided for @yesMark.
  ///
  /// In en, this message translates to:
  /// **'Yes, mark them'**
  String get yesMark;

  /// No description provided for @arrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get arrived;

  /// No description provided for @arrivedAt.
  ///
  /// In en, this message translates to:
  /// **'Arrived {time}'**
  String arrivedAt(String time);

  /// No description provided for @addRider.
  ///
  /// In en, this message translates to:
  /// **'Add a rider'**
  String get addRider;

  /// No description provided for @fromOtherBus.
  ///
  /// In en, this message translates to:
  /// **'From another bus'**
  String get fromOtherBus;

  /// No description provided for @notEnrolled.
  ///
  /// In en, this message translates to:
  /// **'Not enrolled for the bus'**
  String get notEnrolled;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Name or admission no.'**
  String get searchHint;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @typeTwoLetters.
  ///
  /// In en, this message translates to:
  /// **'Type 2 letters or more.'**
  String get typeTwoLetters;

  /// No description provided for @searchNeedsSignal.
  ///
  /// In en, this message translates to:
  /// **'Searching needs signal. Try again when you have it.'**
  String get searchNeedsSignal;

  /// No description provided for @noStudentFound.
  ///
  /// In en, this message translates to:
  /// **'No student found.'**
  String get noStudentFound;

  /// No description provided for @onTrip.
  ///
  /// In en, this message translates to:
  /// **'On {trip} · {vehicle}'**
  String onTrip(String trip, String vehicle);

  /// No description provided for @theirStop.
  ///
  /// In en, this message translates to:
  /// **'Their stop'**
  String get theirStop;

  /// No description provided for @chooseStop.
  ///
  /// In en, this message translates to:
  /// **'Choose their stop.'**
  String get chooseStop;

  /// No description provided for @whyRides.
  ///
  /// In en, this message translates to:
  /// **'Why do they ride this bus?'**
  String get whyRides;

  /// No description provided for @chooseWhy.
  ///
  /// In en, this message translates to:
  /// **'Choose why.'**
  String get chooseWhy;

  /// No description provided for @writeWhy.
  ///
  /// In en, this message translates to:
  /// **'Write why.'**
  String get writeWhy;

  /// No description provided for @onBusNow.
  ///
  /// In en, this message translates to:
  /// **'On the bus now'**
  String get onBusNow;

  /// No description provided for @saveRider.
  ///
  /// In en, this message translates to:
  /// **'Add rider'**
  String get saveRider;

  /// No description provided for @riderAdded.
  ///
  /// In en, this message translates to:
  /// **'Added. It goes to the office when there is signal.'**
  String get riderAdded;

  /// No description provided for @changeStudent.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeStudent;

  /// No description provided for @xrOwnBusBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Own bus broke down'**
  String get xrOwnBusBreakdown;

  /// No description provided for @xrMissedOwnBus.
  ///
  /// In en, this message translates to:
  /// **'Missed own bus'**
  String get xrMissedOwnBus;

  /// No description provided for @xrParentRequest.
  ///
  /// In en, this message translates to:
  /// **'Parents asked'**
  String get xrParentRequest;

  /// No description provided for @xrSchoolEvent.
  ///
  /// In en, this message translates to:
  /// **'School event'**
  String get xrSchoolEvent;

  /// No description provided for @xrEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get xrEmergency;

  /// No description provided for @xrOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get xrOther;

  /// No description provided for @stillOnBusNames.
  ///
  /// In en, this message translates to:
  /// **'Still marked on the bus: {names}. Mark them in Riders first.'**
  String stillOnBusNames(String names);

  /// No description provided for @labelMark.
  ///
  /// In en, this message translates to:
  /// **'{what} · {who} · {trip}'**
  String labelMark(String what, String who, String trip);

  /// No description provided for @labelMarkMany.
  ///
  /// In en, this message translates to:
  /// **'{what} · {count} riders · {trip}'**
  String labelMarkMany(String what, int count, String trip);

  /// No description provided for @labelArrive.
  ///
  /// In en, this message translates to:
  /// **'Arrived · {stop} · {trip}'**
  String labelArrive(String stop, String trip);

  /// No description provided for @labelAddRider.
  ///
  /// In en, this message translates to:
  /// **'Add rider · {who} · {trip}'**
  String labelAddRider(String who, String trip);

  /// No description provided for @navRecords.
  ///
  /// In en, this message translates to:
  /// **'My work'**
  String get navRecords;

  /// No description provided for @recordsTitle.
  ///
  /// In en, this message translates to:
  /// **'My work'**
  String get recordsTitle;

  /// No description provided for @recordsAsOf.
  ///
  /// In en, this message translates to:
  /// **'No signal: as of {time}.'**
  String recordsAsOf(String time);

  /// No description provided for @recordsNever.
  ///
  /// In en, this message translates to:
  /// **'No signal yet: this fills in once there is.'**
  String get recordsNever;

  /// No description provided for @waitingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 waiting for the office} other{{count} waiting for the office}}'**
  String waitingCount(int count);

  /// No description provided for @nothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get nothingYet;

  /// No description provided for @openProblems.
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get openProblems;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @fromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toLabel;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @vehicleLabel.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get vehicleLabel;

  /// No description provided for @chooseVehicle.
  ///
  /// In en, this message translates to:
  /// **'Choose the vehicle.'**
  String get chooseVehicle;

  /// No description provided for @officeSays.
  ///
  /// In en, this message translates to:
  /// **'Office: {text}'**
  String officeSays(String text);

  /// No description provided for @toBeforeFrom.
  ///
  /// In en, this message translates to:
  /// **'The last day is before the first.'**
  String get toBeforeFrom;

  /// No description provided for @withdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get withdraw;

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveTitle;

  /// No description provided for @applyLeave.
  ///
  /// In en, this message translates to:
  /// **'Apply for leave'**
  String get applyLeave;

  /// No description provided for @halfDay.
  ///
  /// In en, this message translates to:
  /// **'Half day'**
  String get halfDay;

  /// No description provided for @halfDayOneDay.
  ///
  /// In en, this message translates to:
  /// **'A half day is one day.'**
  String get halfDayOneDay;

  /// No description provided for @leaveType.
  ///
  /// In en, this message translates to:
  /// **'Kind of leave'**
  String get leaveType;

  /// No description provided for @chooseLeaveType.
  ///
  /// In en, this message translates to:
  /// **'Choose the kind of leave.'**
  String get chooseLeaveType;

  /// No description provided for @leaveReason.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get leaveReason;

  /// No description provided for @leaveCasual.
  ///
  /// In en, this message translates to:
  /// **'Casual'**
  String get leaveCasual;

  /// No description provided for @leaveSick.
  ///
  /// In en, this message translates to:
  /// **'Sick'**
  String get leaveSick;

  /// No description provided for @leaveEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get leaveEarned;

  /// No description provided for @leaveEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get leaveEmergency;

  /// No description provided for @leaveOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get leaveOther;

  /// No description provided for @leaveDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String leaveDays(int count);

  /// No description provided for @leaveApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied. The office decides; you see it here.'**
  String get leaveApplied;

  /// No description provided for @withdrawLeave.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this leave?'**
  String get withdrawLeave;

  /// No description provided for @noLeave.
  ///
  /// In en, this message translates to:
  /// **'No leave yet.'**
  String get noLeave;

  /// No description provided for @stApplied.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the office'**
  String get stApplied;

  /// No description provided for @stApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get stApproved;

  /// No description provided for @stRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get stRejected;

  /// No description provided for @stWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get stWithdrawn;

  /// No description provided for @stClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get stClosed;

  /// No description provided for @labelLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave {from} – {to}'**
  String labelLeave(String from, String to);

  /// No description provided for @labelLeaveCancel.
  ///
  /// In en, this message translates to:
  /// **'Withdraw leave {from}'**
  String labelLeaveCancel(String from);

  /// No description provided for @fuelTitle.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get fuelTitle;

  /// No description provided for @addFuel.
  ///
  /// In en, this message translates to:
  /// **'Add fuel'**
  String get addFuel;

  /// No description provided for @litres.
  ///
  /// In en, this message translates to:
  /// **'Litres'**
  String get litres;

  /// No description provided for @rateLabel.
  ///
  /// In en, this message translates to:
  /// **'Rate per litre (₹)'**
  String get rateLabel;

  /// No description provided for @fuelAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount paid (₹)'**
  String get fuelAmount;

  /// No description provided for @amountMismatch.
  ///
  /// In en, this message translates to:
  /// **'Litres × rate is {expected}. Check the amount.'**
  String amountMismatch(String expected);

  /// No description provided for @litresInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the litres.'**
  String get litresInvalid;

  /// No description provided for @fuelStation.
  ///
  /// In en, this message translates to:
  /// **'Fuel station'**
  String get fuelStation;

  /// No description provided for @fullTank.
  ///
  /// In en, this message translates to:
  /// **'Filled the tank full'**
  String get fullTank;

  /// No description provided for @payFuelCard.
  ///
  /// In en, this message translates to:
  /// **'Fuel card'**
  String get payFuelCard;

  /// No description provided for @fuelSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. The office checks it.'**
  String get fuelSaved;

  /// No description provided for @noFuel.
  ///
  /// In en, this message translates to:
  /// **'No fuel entries yet.'**
  String get noFuel;

  /// No description provided for @vfPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the office\'s check'**
  String get vfPending;

  /// No description provided for @vfVerified.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get vfVerified;

  /// No description provided for @vfRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get vfRejected;

  /// No description provided for @labelFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel {litres} L · {vehicle}'**
  String labelFuel(String litres, String vehicle);

  /// No description provided for @serviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle service'**
  String get serviceTitle;

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @recordService.
  ///
  /// In en, this message translates to:
  /// **'Record a service'**
  String get recordService;

  /// No description provided for @serviceKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get serviceKind;

  /// No description provided for @svcPeriodic.
  ///
  /// In en, this message translates to:
  /// **'Periodic service'**
  String get svcPeriodic;

  /// No description provided for @svcRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get svcRepair;

  /// No description provided for @svcTyre.
  ///
  /// In en, this message translates to:
  /// **'Tyre'**
  String get svcTyre;

  /// No description provided for @svcBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get svcBattery;

  /// No description provided for @svcAccident.
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get svcAccident;

  /// No description provided for @svcOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get svcOther;

  /// No description provided for @serviceDate.
  ///
  /// In en, this message translates to:
  /// **'Done on'**
  String get serviceDate;

  /// No description provided for @workshop.
  ///
  /// In en, this message translates to:
  /// **'Workshop'**
  String get workshop;

  /// No description provided for @nextDueDate.
  ///
  /// In en, this message translates to:
  /// **'Next service on'**
  String get nextDueDate;

  /// No description provided for @nextDueKm.
  ///
  /// In en, this message translates to:
  /// **'Next service at (km)'**
  String get nextDueKm;

  /// No description provided for @downtimeDays.
  ///
  /// In en, this message translates to:
  /// **'Days off the road'**
  String get downtimeDays;

  /// No description provided for @problemPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get problemPhoto;

  /// No description provided for @serviceAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get serviceAmount;

  /// No description provided for @ssReported.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get ssReported;

  /// No description provided for @ssInWorkshop.
  ///
  /// In en, this message translates to:
  /// **'In the workshop'**
  String get ssInWorkshop;

  /// No description provided for @ssCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get ssCompleted;

  /// No description provided for @ssCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get ssCancelled;

  /// No description provided for @toWorkshop.
  ///
  /// In en, this message translates to:
  /// **'In the workshop'**
  String get toWorkshop;

  /// No description provided for @readyBy.
  ///
  /// In en, this message translates to:
  /// **'Ready by {date}'**
  String readyBy(String date);

  /// No description provided for @expectedReady.
  ///
  /// In en, this message translates to:
  /// **'Ready by'**
  String get expectedReady;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get markDone;

  /// No description provided for @cancelIt.
  ///
  /// In en, this message translates to:
  /// **'Cancel it'**
  String get cancelIt;

  /// No description provided for @serviceSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. The office checks it.'**
  String get serviceSaved;

  /// No description provided for @noServices.
  ///
  /// In en, this message translates to:
  /// **'Nothing reported yet.'**
  String get noServices;

  /// No description provided for @followUp.
  ///
  /// In en, this message translates to:
  /// **'Follow up'**
  String get followUp;

  /// No description provided for @labelServiceReport.
  ///
  /// In en, this message translates to:
  /// **'Problem · {vehicle}'**
  String labelServiceReport(String vehicle);

  /// No description provided for @labelServiceRecord.
  ///
  /// In en, this message translates to:
  /// **'Service · {vehicle}'**
  String labelServiceRecord(String vehicle);

  /// No description provided for @labelServiceUpdate.
  ///
  /// In en, this message translates to:
  /// **'{what} · {vehicle}'**
  String labelServiceUpdate(String what, String vehicle);

  /// No description provided for @vcTitle.
  ///
  /// In en, this message translates to:
  /// **'Alternate vehicle'**
  String get vcTitle;

  /// No description provided for @askVehicle.
  ///
  /// In en, this message translates to:
  /// **'Ask for another vehicle'**
  String get askVehicle;

  /// No description provided for @vcVehicle.
  ///
  /// In en, this message translates to:
  /// **'Which bus is off the road?'**
  String get vcVehicle;

  /// No description provided for @vcTrips.
  ///
  /// In en, this message translates to:
  /// **'Which trips (none chosen: all)'**
  String get vcTrips;

  /// No description provided for @vcReason.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get vcReason;

  /// No description provided for @vcrService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get vcrService;

  /// No description provided for @vcrBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Breakdown'**
  String get vcrBreakdown;

  /// No description provided for @vcrAccident.
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get vcrAccident;

  /// No description provided for @vcrDocExpired.
  ///
  /// In en, this message translates to:
  /// **'Papers expired'**
  String get vcrDocExpired;

  /// No description provided for @vcrNoDriver.
  ///
  /// In en, this message translates to:
  /// **'No driver'**
  String get vcrNoDriver;

  /// No description provided for @vcrOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get vcrOther;

  /// No description provided for @vcRuns.
  ///
  /// In en, this message translates to:
  /// **'{vehicle} runs instead'**
  String vcRuns(String vehicle);

  /// No description provided for @vcTripsChanged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip changed} other{{count} trips changed}}'**
  String vcTripsChanged(int count);

  /// No description provided for @noVehicleChanges.
  ///
  /// In en, this message translates to:
  /// **'No requests yet.'**
  String get noVehicleChanges;

  /// No description provided for @vcSaved.
  ///
  /// In en, this message translates to:
  /// **'Sent to the office.'**
  String get vcSaved;

  /// No description provided for @vcTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most 31 days at a time.'**
  String get vcTooLong;

  /// No description provided for @withdrawRequest.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this request?'**
  String get withdrawRequest;

  /// No description provided for @labelVehicleChange.
  ///
  /// In en, this message translates to:
  /// **'Alternate for {vehicle} · {from}'**
  String labelVehicleChange(String vehicle, String from);

  /// No description provided for @labelVehicleChangeCancel.
  ///
  /// In en, this message translates to:
  /// **'Withdraw request · {vehicle}'**
  String labelVehicleChangeCancel(String vehicle);

  /// No description provided for @monthTitle.
  ///
  /// In en, this message translates to:
  /// **'My month'**
  String get monthTitle;

  /// No description provided for @kmDriven.
  ///
  /// In en, this message translates to:
  /// **'{km} km driven'**
  String kmDriven(String km);

  /// No description provided for @tripsDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip done} other{{count} trips done}}'**
  String tripsDone(int count);

  /// No description provided for @kmByMonth.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get kmByMonth;

  /// No description provided for @monthTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get monthTrips;

  /// No description provided for @myExpenses.
  ///
  /// In en, this message translates to:
  /// **'My expenses'**
  String get myExpenses;

  /// No description provided for @myDocuments.
  ///
  /// In en, this message translates to:
  /// **'My documents'**
  String get myDocuments;

  /// No description provided for @docExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date} · {days} days left'**
  String docExpires(String date, int days);

  /// No description provided for @docExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired on {date}'**
  String docExpired(String date);

  /// No description provided for @historyOffline.
  ///
  /// In en, this message translates to:
  /// **'No signal: showing the copy kept before.'**
  String get historyOffline;

  /// No description provided for @historyNone.
  ///
  /// In en, this message translates to:
  /// **'This needs signal the first time.'**
  String get historyNone;

  /// No description provided for @noTripsMonth.
  ///
  /// In en, this message translates to:
  /// **'No trips this month.'**
  String get noTripsMonth;

  /// No description provided for @docPsvBadge.
  ///
  /// In en, this message translates to:
  /// **'PSV badge'**
  String get docPsvBadge;

  /// No description provided for @docLicence.
  ///
  /// In en, this message translates to:
  /// **'Driving licence'**
  String get docLicence;

  /// No description provided for @docMedical.
  ///
  /// In en, this message translates to:
  /// **'Medical fitness'**
  String get docMedical;

  /// No description provided for @docPolice.
  ///
  /// In en, this message translates to:
  /// **'Police verification'**
  String get docPolice;

  /// No description provided for @docIdProof.
  ///
  /// In en, this message translates to:
  /// **'ID proof'**
  String get docIdProof;

  /// No description provided for @docTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get docTraining;

  /// No description provided for @docOther.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get docOther;

  /// No description provided for @alternateToday.
  ///
  /// In en, this message translates to:
  /// **'Alternate vehicle today: {vehicle} runs instead of {usual}'**
  String alternateToday(String vehicle, String usual);

  /// No description provided for @gpsNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Following bus {bus}'**
  String gpsNoticeTitle(String bus);

  /// No description provided for @gpsNoticeText.
  ///
  /// In en, this message translates to:
  /// **'Parents and the office see where the bus is until the trip ends.'**
  String get gpsNoticeText;

  /// No description provided for @gpsOn.
  ///
  /// In en, this message translates to:
  /// **'Sharing the bus\'s position'**
  String get gpsOn;

  /// No description provided for @gpsLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off: parents and the office cannot see the bus.'**
  String get gpsLocationOff;

  /// No description provided for @gpsNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'The app may not use the location: parents and the office cannot see the bus.'**
  String get gpsNotAllowed;

  /// No description provided for @gpsTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get gpsTurnOn;

  /// No description provided for @gpsAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get gpsAllow;

  /// No description provided for @noticeLeaveApproved.
  ///
  /// In en, this message translates to:
  /// **'Leave approved'**
  String get noticeLeaveApproved;

  /// No description provided for @noticeLeaveRejected.
  ///
  /// In en, this message translates to:
  /// **'Leave not approved'**
  String get noticeLeaveRejected;

  /// No description provided for @noticeFuelRejected.
  ///
  /// In en, this message translates to:
  /// **'Fuel entry not accepted'**
  String get noticeFuelRejected;

  /// No description provided for @noticeServiceRejected.
  ///
  /// In en, this message translates to:
  /// **'Service record not accepted'**
  String get noticeServiceRejected;

  /// No description provided for @noticeVehicleApproved.
  ///
  /// In en, this message translates to:
  /// **'Alternate vehicle approved'**
  String get noticeVehicleApproved;

  /// No description provided for @noticeVehicleRejected.
  ///
  /// In en, this message translates to:
  /// **'Alternate vehicle not approved'**
  String get noticeVehicleRejected;

  /// No description provided for @noticeExpenseApproved.
  ///
  /// In en, this message translates to:
  /// **'Expense approved'**
  String get noticeExpenseApproved;

  /// No description provided for @noticeExpenseRejected.
  ///
  /// In en, this message translates to:
  /// **'Expense not approved'**
  String get noticeExpenseRejected;

  /// No description provided for @noticeExpensePaid.
  ///
  /// In en, this message translates to:
  /// **'Expense paid back'**
  String get noticeExpensePaid;

  /// No description provided for @noticeRunsInstead.
  ///
  /// In en, this message translates to:
  /// **'{bus} runs instead of {usual}.'**
  String noticeRunsInstead(String bus, String usual);

  /// No description provided for @noticeTripVehicle.
  ///
  /// In en, this message translates to:
  /// **'Another bus for {trip}'**
  String noticeTripVehicle(String trip);

  /// No description provided for @noticeTripCancelled.
  ///
  /// In en, this message translates to:
  /// **'Trip {trip} cancelled'**
  String noticeTripCancelled(String trip);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateNone.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version.'**
  String get updateNone;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'New version'**
  String get updateTitle;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready to install.'**
  String updateReady(String version);

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String updateDownloading(int percent);

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update could not be installed.'**
  String get updateFailed;

  /// No description provided for @stTakenBack.
  ///
  /// In en, this message translates to:
  /// **'Taken back by the office'**
  String get stTakenBack;

  /// No description provided for @noticeLeaveTakenBack.
  ///
  /// In en, this message translates to:
  /// **'Leave taken back by the office'**
  String get noticeLeaveTakenBack;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
