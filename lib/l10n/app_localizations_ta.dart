// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appName => 'FIT Transport Crew';

  @override
  String get loginTitle => 'உள்நுழைக';

  @override
  String get loginSubtitle =>
      'பள்ளிப் பேருந்து ஓட்டுநர்கள், உதவியாளர்கள், நடத்துநர்களுக்கு';

  @override
  String get mobileLabel => 'மொபைல் எண்';

  @override
  String get mobileHint => '10 இலக்க மொபைல் எண்';

  @override
  String get passwordLabel => 'கடவுச்சொல்';

  @override
  String get signIn => 'உள்நுழைக';

  @override
  String get signInWithOtp => 'OTP மூலம் உள்நுழைக';

  @override
  String get signInWithPassword => 'கடவுச்சொல் மூலம் உள்நுழைக';

  @override
  String get mobileInvalid => 'உங்கள் 10 இலக்க மொபைல் எண்ணை உள்ளிடவும்.';

  @override
  String get passwordRequired => 'உங்கள் கடவுச்சொல்லை உள்ளிடவும்.';

  @override
  String get otpTitle => 'OTP மூலம் உள்நுழைக';

  @override
  String get otpWhy =>
      'போக்குவரத்து அலுவலகத்தில் உள்ள உங்கள் மொபைல் எண்ணுக்கு SMS மூலம் OTP அனுப்பப்படும்.';

  @override
  String get sendOtp => 'OTP அனுப்பு';

  @override
  String otpSentTo(String mobile) {
    return '$mobile எண்ணுக்கு அனுப்பிய 6 இலக்க OTP-ஐ உள்ளிடவும்.';
  }

  @override
  String resendIn(int seconds) {
    return '$seconds வினாடியில் மீண்டும் அனுப்பலாம்';
  }

  @override
  String get resend => 'மீண்டும் அனுப்பு';

  @override
  String get verify => 'சரிபார்';

  @override
  String get otpNotFound =>
      'இந்த மொபைல் எண் இந்தச் செயலிக்குப் பதிவு செய்யப்படவில்லை. போக்குவரத்து அலுவலகத்தைக் கேளுங்கள்.';

  @override
  String otpWait(int seconds) {
    return 'மீண்டும் கேட்கும் முன் $seconds வினாடி காத்திருக்கவும்.';
  }

  @override
  String get otpLimit =>
      'இந்த ஒரு மணி நேரத்தில் அதிக OTP-கள் கேட்கப்பட்டன. பின்னர் முயலவும் அல்லது கடவுச்சொல் மூலம் உள்நுழையவும்.';

  @override
  String get otpNotSet =>
      'SMS இன்னும் அமைக்கப்படவில்லை. கடவுச்சொல் மூலம் உள்நுழையவும் அல்லது போக்குவரத்து அலுவலகத்தைக் கேளுங்கள்.';

  @override
  String get otpFailed => 'SMS அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get setPasswordTitle => 'உங்கள் கடவுச்சொல்லைத் தேர்ந்தெடுக்கவும்';

  @override
  String get setPasswordWhy =>
      'உங்களுக்கு மட்டுமே தெரிந்த கடவுச்சொல்லைத் தேர்ந்தெடுக்கவும். உங்கள் மொபைல் எண்ணும் இந்தக் கடவுச்சொல்லும் கொண்டு உள்நுழைவீர்கள்.';

  @override
  String get currentPassword => 'தற்போதைய கடவுச்சொல்';

  @override
  String get newPassword => 'புதிய கடவுச்சொல்';

  @override
  String get confirmPassword =>
      'புதிய கடவுச்சொல்லை மீண்டும் தட்டச்சு செய்யவும்';

  @override
  String get passwordRule =>
      '6 அல்லது அதற்கு மேற்பட்ட எழுத்துகள் அல்லது இலக்கங்கள்.';

  @override
  String get passwordsDiffer => 'இரண்டு கடவுச்சொற்களும் ஒன்றாக இல்லை.';

  @override
  String get savePassword => 'கடவுச்சொல்லைச் சேமி';

  @override
  String get passwordSaved => 'கடவுச்சொல் சேமிக்கப்பட்டது.';

  @override
  String get lockTitle => 'உங்கள் PIN-ஐ உள்ளிடவும்';

  @override
  String get lockUseFingerprint => 'கைரேகையைப் பயன்படுத்து';

  @override
  String get lockFingerprintReason => 'FIT Transport Crew-ஐத் திற';

  @override
  String get lockWrongPin => 'தவறான PIN.';

  @override
  String get lockForgot => 'PIN மறந்துவிட்டதா? வெளியேறவும்';

  @override
  String get homeTitle => 'என் பயணங்கள்';

  @override
  String get noTrips => 'இந்த நாளில் உங்களுக்குப் பயணங்கள் இல்லை.';

  @override
  String get noTripsWhy =>
      'அலுவலகம் பயணங்களை உருவாக்கியதும் (முந்தைய நாள் இரவு 9 மணிக்கு) அவை இங்கே தெரியும்.';

  @override
  String offlineBanner(String time) {
    return 'சிக்னல் இல்லை. $time-க்குச் சேமித்த பயணங்கள் காட்டப்படுகின்றன.';
  }

  @override
  String get offlineNever =>
      'சிக்னல் இல்லை; இந்த போனில் இன்னும் பயணங்கள் சேமிக்கப்படவில்லை.';

  @override
  String updatedAt(String time) {
    return '$time-க்குப் புதுப்பிக்கப்பட்டது';
  }

  @override
  String waitingItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகள் அனுப்பக் காத்திருக்கின்றன',
      one: '1 பதிவு அனுப்பக் காத்திருக்கிறது',
    );
    return '$_temp0';
  }

  @override
  String get pickup => 'பிக்கப்';

  @override
  String get drop => 'டிராப்';

  @override
  String get statusScheduled => 'திட்டமிடப்பட்டது';

  @override
  String get statusInProgress => 'வழியில்';

  @override
  String get statusCompleted => 'முடிந்தது';

  @override
  String get statusCancelled => 'ரத்து செய்யப்பட்டது';

  @override
  String get statusAborted => 'நிறுத்தப்பட்டது';

  @override
  String get roleDriver => 'ஓட்டுநர்';

  @override
  String get roleAttender => 'உதவியாளர்';

  @override
  String get roleConductor => 'நடத்துநர்';

  @override
  String get roleSupervisor => 'மேற்பார்வையாளர்';

  @override
  String studentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count மாணவர்கள்',
      one: '1 மாணவர்',
    );
    return '$_temp0';
  }

  @override
  String staffCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ஊழியர்கள்',
      one: '1 ஊழியர்',
    );
    return '$_temp0';
  }

  @override
  String replacementOf(String vehicle) {
    return 'மாற்றுப் பயணம்: $vehicle பழுதானது அல்லது மாற்றப்பட்டது';
  }

  @override
  String cancelledBecause(String reason) {
    return 'ரத்து: $reason';
  }

  @override
  String get stops => 'நிறுத்தங்கள்';

  @override
  String get crew => 'பணிக்குழு';

  @override
  String get you => 'நீங்கள்';

  @override
  String expectedAtStop(int count) {
    return '$count பேர் வர வேண்டும்';
  }

  @override
  String get navTrips => 'பயணங்கள்';

  @override
  String get navSettings => 'அமைப்புகள்';

  @override
  String get settingsTitle => 'அமைப்புகள்';

  @override
  String get appLock => 'செயலி பூட்டு';

  @override
  String get appLockWhy => 'செயலி திறக்கும்போது PIN கேட்கவும்';

  @override
  String get setPin => '4 இலக்க PIN-ஐத் தேர்ந்தெடுக்கவும்';

  @override
  String get confirmPin => 'PIN-ஐ மீண்டும் உள்ளிடவும்';

  @override
  String get pinsDiffer => 'PIN-கள் ஒன்றாக இல்லை. மீண்டும் தொடங்கவும்.';

  @override
  String get useFingerprint => 'கைரேகையும் பயன்படுத்து';

  @override
  String get changePassword => 'கடவுச்சொல்லை மாற்று';

  @override
  String get waitingTitle => 'அனுப்பக் காத்திருப்பவை';

  @override
  String get nothingWaiting =>
      'எதுவும் காத்திருக்கவில்லை: அனைத்தும் அலுவலகத்திடம் உள்ளன.';

  @override
  String get sendNow => 'இப்போது அனுப்பு';

  @override
  String get retry => 'மீண்டும் அனுப்பு';

  @override
  String get discard => 'நீக்கு';

  @override
  String refused(String reason) {
    return 'ஏற்கப்படவில்லை: $reason';
  }

  @override
  String get signOut => 'வெளியேறு';

  @override
  String get signOutConfirm => 'FIT Transport Crew-இலிருந்து வெளியேறவா?';

  @override
  String signOutLoses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இன்னும் அனுப்பாத $count பதிவுகள் இழக்கப்படும்.',
      one: 'இன்னும் அனுப்பாத 1 பதிவு இழக்கப்படும்.',
    );
    return '$_temp0';
  }

  @override
  String get cancel => 'ரத்து';

  @override
  String version(String version) {
    return 'பதிப்பு $version';
  }

  @override
  String get sessionEnded =>
      'நீங்கள் வெளியேற்றப்பட்டீர்கள். மீண்டும் உள்நுழையவும்.';

  @override
  String get maintenance =>
      'செயலி புதுப்பிக்கப்படுகிறது. சில நிமிடங்களில் மீண்டும் முயலவும்.';

  @override
  String get noInternet =>
      'இணைய இணைப்பு இல்லை. சிக்னல் கிடைத்ததும் மீண்டும் முயலவும்.';

  @override
  String get tryAgain => 'மீண்டும் முயல்க';

  @override
  String get pullToRefresh => 'புதுப்பிக்கக் கீழே இழுக்கவும்';

  @override
  String get checkIn => 'வருகை பதிவு';

  @override
  String checkedInAt(String time) {
    return '$time-க்கு வருகை பதிவானது';
  }

  @override
  String get preTripChecklist => 'பயணத்துக்கு முன் சரிபார்ப்பு';

  @override
  String get postTripChecklist => 'பயணத்துக்குப் பின் சரிபார்ப்பு';

  @override
  String checklistProgress(int done, int total) {
    return '$total-இல் $done பதிலளிக்கப்பட்டது';
  }

  @override
  String get checklistAllOk => 'எல்லாச் சரிபார்ப்புகளும் முடிந்தன';

  @override
  String checklistBlocks(String items) {
    return 'சரியில்லை: $items. பயணத்தைத் தொடங்க முடியாது. போக்குவரத்து அலுவலகத்தை அழைக்கவும்.';
  }

  @override
  String get startTrip => 'பயணத்தைத் தொடங்கு';

  @override
  String startFrom(String time) {
    return '$time முதல் தொடங்கலாம்';
  }

  @override
  String notToday(String date) {
    return 'இந்தப் பயணம் $date அன்று.';
  }

  @override
  String get endTrip => 'பயணத்தை முடி';

  @override
  String get cancelTrip => 'பயணத்தை ரத்து செய்';

  @override
  String get stopTrip => 'பயணத்தை நிறுத்து';

  @override
  String get addExpense => 'செலவைச் சேர்';

  @override
  String get sos => 'SOS';

  @override
  String get driverOnly => 'ஓட்டுநர் இந்தப் பயணத்தைத் தொடங்கி முடிப்பார்.';

  @override
  String startedAt(String time, String km) {
    return '$time-க்கு $km கி.மீ-இல் தொடங்கியது';
  }

  @override
  String endedAt(String time, String km) {
    return '$time-க்கு $km கி.மீ-இல் முடிந்தது';
  }

  @override
  String kmRun(String km) {
    return '$km கி.மீ';
  }

  @override
  String get waitingToSend => 'அனுப்பக் காத்திருக்கிறது';

  @override
  String notAccepted(String reason) {
    return 'ஏற்கப்படவில்லை: $reason';
  }

  @override
  String get fixIt => 'சரிசெய்';

  @override
  String get tripExpenses => 'செலவுகள்';

  @override
  String stoppedBecause(String reason) {
    return 'நிறுத்தப்பட்டது: $reason';
  }

  @override
  String get checklistBefore => 'பயணத்துக்கு முன்';

  @override
  String get answerOk => 'சரி';

  @override
  String get answerFail => 'சரியில்லை';

  @override
  String get answerNa => 'பொருந்தாது';

  @override
  String get mustCheck => 'கட்டாயம் சரிபார்க்கவும்';

  @override
  String get whatIsWrong => 'என்ன பிரச்சனை?';

  @override
  String get writeWhatIsWrong => 'என்ன பிரச்சனை என்று எழுதவும்.';

  @override
  String get takePhoto => 'புகைப்படம் எடு';

  @override
  String get retakePhoto => 'மீண்டும் எடு';

  @override
  String get photoNeeded => 'புகைப்படம் எடுக்கவும்.';

  @override
  String get photoFailed => 'புகைப்படம் எடுக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get saveChecklist => 'சரிபார்ப்பைச் சேமி';

  @override
  String get answerMarked => '* குறியிட்ட ஒவ்வொன்றுக்கும் பதிலளிக்கவும்.';

  @override
  String get checklistSaved => 'சரிபார்ப்பு சேமிக்கப்பட்டது.';

  @override
  String get noChecklist =>
      'பயணத்தின் இந்தப் பகுதிக்குப் பள்ளி எந்தச் சரிபார்ப்பும் வைக்கவில்லை.';

  @override
  String get startTitle => 'பயணத்தைத் தொடங்கு';

  @override
  String get odometerLabel => 'ஓடோமீட்டர் அளவு (கி.மீ)';

  @override
  String lastReading(String vehicle, String km) {
    return '$vehicle-இன் கடைசி அளவு: $km கி.மீ';
  }

  @override
  String get odometerMissing => 'ஓடோமீட்டர் அளவை உள்ளிடவும்.';

  @override
  String odometerBelowLast(String km) {
    return 'இது பேருந்தின் கடைசி அளவான $km கி.மீ-ஐ விடக் குறைவு. மீட்டரைச் சரிபார்க்கவும்.';
  }

  @override
  String odometerBelowStart(String km) {
    return 'இது தொடக்க அளவை ($km கி.மீ) விடக் குறைவு.';
  }

  @override
  String odometerTooFar(String km, String max) {
    return 'ஒரே பயணத்தில் $km கி.மீ என்பது $max கி.மீ வரம்பை விட அதிகம். மீட்டரைச் சரிபார்க்கவும்.';
  }

  @override
  String get meterPhoto => 'மீட்டரின் புகைப்படம்';

  @override
  String get meterPhotoNeeded => 'மீட்டரைப் புகைப்படம் எடுக்கவும்.';

  @override
  String tooEarly(String time) {
    return 'இந்தப் பயணத்தை $time முதல் தொடங்கலாம்.';
  }

  @override
  String get tripStarted => 'பயணம் தொடங்கியது.';

  @override
  String get savedWillSend =>
      'போனில் சேமிக்கப்பட்டது. சிக்னல் கிடைத்ததும் அலுவலகத்துக்குச் செல்லும்.';

  @override
  String get endTitle => 'பயணத்தை முடி';

  @override
  String thisTripKm(String km) {
    return 'இந்தப் பயணம் $km கி.மீ';
  }

  @override
  String get beforeYouEnd => 'முடிக்கும் முன்';

  @override
  String stillOnBus(String what, String names) {
    return '$what: $names';
  }

  @override
  String get closeCheckOffline =>
      'இப்போது சிக்னல் இல்லை: பேருந்தில் இன்னும் யார் இருப்பதாகக் குறிக்கப்பட்டுள்ளனர் என்பது அனுப்பும்போது சரிபார்க்கப்படும்.';

  @override
  String get nobodyOnBus => 'பேருந்தில் யாரும் இருப்பதாகக் குறிக்கப்படவில்லை.';

  @override
  String get postChecksNeeded =>
      'பயணத்துக்குப் பின் சரிபார்ப்புகளுக்குப் பதிலளிக்கவும்.';

  @override
  String get tripEnded => 'பயணம் முடிந்தது.';

  @override
  String get cancelTitle => 'இந்தப் பயணத்தை ரத்து செய்';

  @override
  String get cancelWhy =>
      'பயணம் தொடங்கவில்லை. அலுவலகமும் பெற்றோரும் இதை ரத்து என்று பார்ப்பார்கள்.';

  @override
  String get stopTitle => 'இந்தப் பயணத்தை நிறுத்து';

  @override
  String get stopWhy =>
      'பயணம் தொடங்கிவிட்டது, தொடர முடியாது (பழுது, விபத்து). ஒவ்வொரு குழந்தையும் பாதுகாப்பாக இருப்பதை உறுதிசெய்து போக்குவரத்து அலுவலகத்தை அழைக்கவும்.';

  @override
  String get reasonLabel => 'காரணம்';

  @override
  String get chooseReason => 'காரணத்தைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get whatHappened => 'என்ன நடந்தது';

  @override
  String get writeWhatHappened => 'என்ன நடந்தது என்று எழுதவும்.';

  @override
  String get tripCancelled => 'பயணம் ரத்து செய்யப்பட்டது.';

  @override
  String get tripStopped => 'பயணம் நிறுத்தப்பட்டது.';

  @override
  String get reasonBreakdown => 'பழுது';

  @override
  String get reasonAccident => 'விபத்து';

  @override
  String get reasonNoDriver => 'ஓட்டுநர் இல்லை';

  @override
  String get reasonHoliday => 'விடுமுறை';

  @override
  String get reasonWeather => 'வானிலை';

  @override
  String get reasonRoadBlock => 'சாலை அடைப்பு';

  @override
  String get reasonStrike => 'வேலைநிறுத்தம்';

  @override
  String get reasonVehicleUnavailable => 'வாகனம் இல்லை';

  @override
  String get reasonMedical => 'மருத்துவக் காரணம்';

  @override
  String get reasonOther => 'மற்றவை';

  @override
  String get expenseTitle => 'செலவைச் சேர்';

  @override
  String get expenseFor => 'எதற்காக';

  @override
  String get chooseExpenseType => 'செலவு எதற்காக என்று தேர்ந்தெடுக்கவும்.';

  @override
  String get amountLabel => 'தொகை (₹)';

  @override
  String get amountInvalid => 'தொகையை உள்ளிடவும் (₹1,00,000 வரை).';

  @override
  String get paidBy => 'செலுத்திய முறை';

  @override
  String get billNo => 'பில் எண் (இருந்தால்)';

  @override
  String get billPhoto => 'பில்லின் புகைப்படம்';

  @override
  String get remarksLabel => 'குறிப்பு';

  @override
  String get otherNeedsRemarks => 'எதற்காக என்று எழுதவும்.';

  @override
  String get saveExpense => 'செலவைச் சேமி';

  @override
  String get expenseSaved => 'செலவு சேமிக்கப்பட்டது.';

  @override
  String get expenseToll => 'சுங்கக் கட்டணம்';

  @override
  String get expenseParking => 'வாகன நிறுத்தக் கட்டணம்';

  @override
  String get expensePuncture => 'பஞ்சர்';

  @override
  String get expenseWash => 'கழுவுதல்';

  @override
  String get expenseMinorRepair => 'சிறு பழுதுநீக்கம்';

  @override
  String get expenseFoodAllowance => 'உணவுப் படி';

  @override
  String get expensePoliceChallan => 'போலீஸ் அபராதம்';

  @override
  String get expenseOther => 'மற்றவை';

  @override
  String get payCash => 'ரொக்கம்';

  @override
  String get payFastag => 'FASTag';

  @override
  String get payUpi => 'UPI';

  @override
  String get payCard => 'கார்டு';

  @override
  String get payCredit => 'கடனாக';

  @override
  String get approvalPending => 'ஒப்புதலுக்குக் காத்திருக்கிறது';

  @override
  String get approvalApproved => 'ஒப்புதல் அளிக்கப்பட்டது';

  @override
  String get approvalRejected => 'நிராகரிக்கப்பட்டது';

  @override
  String get approvalReimbursed => 'திருப்பிச் செலுத்தப்பட்டது';

  @override
  String get sosTitle => 'அவசரம்';

  @override
  String get sosWhat => 'என்ன நடந்தது?';

  @override
  String get eventSos => 'SOS: உடனே உதவி தேவை';

  @override
  String get eventBreakdown => 'பழுது';

  @override
  String get eventAccident => 'விபத்து';

  @override
  String get sosDetails => 'விவரம் (முடிந்தால்)';

  @override
  String get sosSend => 'எச்சரிக்கை அனுப்பு';

  @override
  String get sosSent =>
      'போக்குவரத்து அலுவலகத்துக்கு எச்சரிக்கை அனுப்பப்பட்டது.';

  @override
  String get sosSaved =>
      'சிக்னல் இல்லை: சிக்னல் கிடைத்ததும் எச்சரிக்கை செல்லும். இப்போதே அலுவலகத்தை அழைக்கவும்.';

  @override
  String get callIncharge => 'போக்குவரத்துப் பொறுப்பாளரை அழை';

  @override
  String get noIncharge =>
      'பள்ளி போக்குவரத்துப் பொறுப்பாளரின் எண்ணை அமைக்கவில்லை. அலுவலகத்தை அழைக்கவும்.';

  @override
  String labelCheckIn(String trip) {
    return 'வருகை பதிவு · $trip';
  }

  @override
  String labelChecklist(String trip) {
    return 'சரிபார்ப்பு · $trip';
  }

  @override
  String labelStart(String trip, String km) {
    return 'பயணத் தொடக்கம் · $trip · $km கி.மீ';
  }

  @override
  String labelEnd(String trip, String km) {
    return 'பயண முடிவு · $trip · $km கி.மீ';
  }

  @override
  String labelCancel(String trip) {
    return 'பயணம் ரத்து · $trip';
  }

  @override
  String labelStop(String trip) {
    return 'பயணம் நிறுத்தம் · $trip';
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
  String get riders => 'பயணிகள்';

  @override
  String rosterTitle(String trip) {
    return 'பயணிகள் · $trip';
  }

  @override
  String rosterSummary(int onBus, int marked, int total) {
    return 'பேருந்தில் $onBus · $total-இல் $marked குறிக்கப்பட்டது';
  }

  @override
  String get rosterHowPickup =>
      'குழந்தை ஏறும்போது தட்டவும். வரவில்லை, நிறுத்தத்தில் இல்லை போன்றவற்றுக்கு அழுத்திப் பிடிக்கவும்.';

  @override
  String get rosterHowDrop =>
      'பள்ளியில் குழந்தை ஏறும்போது தட்டவும்; தன் நிறுத்தத்தில் இறங்கும்போது மீண்டும் தட்டவும். மேலும் தேர்வுகளுக்கு அழுத்திப் பிடிக்கவும்.';

  @override
  String tabStudents(int count) {
    return 'மாணவர்கள் · $count';
  }

  @override
  String tabStaff(int count) {
    return 'ஊழியர்கள் · $count';
  }

  @override
  String get noStudents => 'இந்தப் பயணத்தில் மாணவர்கள் இல்லை.';

  @override
  String get noStaffRiders => 'இந்தப் பயணத்தில் ஊழியர்கள் பயணிக்கவில்லை.';

  @override
  String get otherStops => 'மற்ற நிறுத்தங்கள்';

  @override
  String get riderExpected => 'குறிக்கப்படவில்லை';

  @override
  String get riderBoarded => 'பேருந்தில்';

  @override
  String get riderAlighted => 'இறங்கினார்';

  @override
  String get riderAbsent => 'வரவில்லை';

  @override
  String get riderNoShow => 'நிறுத்தத்தில் இல்லை';

  @override
  String get riderParentPickup => 'பெற்றோர் அழைத்துச் சென்றனர்';

  @override
  String get riderReturned => 'பள்ளிக்குத் திரும்பினார்';

  @override
  String get markBoarded => 'ஏறினார்';

  @override
  String get markBoardedAtSchool => 'பள்ளியில் ஏறினார்';

  @override
  String get markDropped => 'தன் நிறுத்தத்தில் இறங்கினார்';

  @override
  String get markOffAtSchool => 'பள்ளியில் இறங்கினார்';

  @override
  String get markReturned =>
      'பள்ளிக்குத் திரும்பினார் (நிறுத்தத்தில் யாரும் இல்லை)';

  @override
  String get markParentPickup => 'பெற்றோர் அழைத்துச் சென்றனர்';

  @override
  String get markAbsent => 'வரவில்லை';

  @override
  String get markNoShow => 'நிறுத்தத்தில் இல்லை';

  @override
  String get markClear => 'குறிக்கப்படவில்லை';

  @override
  String get handover => 'ஒப்படைத்தது';

  @override
  String get handoverName => 'பெயர் (விருப்பம்)';

  @override
  String get handoverWho => 'யாரிடம்';

  @override
  String get relFather => 'தந்தை';

  @override
  String get relMother => 'தாய்';

  @override
  String get relGuardian => 'பாதுகாவலர்';

  @override
  String get relGrandparent => 'தாத்தா / பாட்டி';

  @override
  String get relSibling => 'சகோதரர் / சகோதரி';

  @override
  String get relRelative => 'உறவினர்';

  @override
  String get relOther => 'மற்றவர்';

  @override
  String get saveDropped => 'இங்கே இறங்கினார்';

  @override
  String handedTo(String who) {
    return '$who-இடம் ஒப்படைக்கப்பட்டது';
  }

  @override
  String get toldBefore => 'பெற்றோர் தெரிவித்தனர்';

  @override
  String get riderOtherBus => 'வேறு பேருந்து';

  @override
  String get riderNotEnrolled => 'பதிவு இல்லை';

  @override
  String get allBoarded => 'அனைவரும் பள்ளியில் ஏறினர்';

  @override
  String get allBoardedTitle => 'பள்ளியில் யார் ஏறினார்கள்?';

  @override
  String get allBoardedHint =>
      'பேருந்துக்கு வராத குழந்தையின் குறியை நீக்கவும்.';

  @override
  String boardedCount(int count) {
    return 'ஏறியவர்கள் ($count)';
  }

  @override
  String get allOff => 'அனைவரும் பள்ளியில் இறங்கினர்';

  @override
  String allOffConfirm(int count) {
    return 'பேருந்தில் உள்ள $count பேரையும் பள்ளியில் இறங்கியதாகக் குறிக்கவா?';
  }

  @override
  String get yesMark => 'ஆம், குறி';

  @override
  String get arrived => 'வந்தடைந்தது';

  @override
  String arrivedAt(String time) {
    return '$time-க்கு வந்தடைந்தது';
  }

  @override
  String get addRider => 'பயணியைச் சேர்';

  @override
  String get fromOtherBus => 'வேறு பேருந்திலிருந்து';

  @override
  String get notEnrolled => 'இந்தப் பேருந்துக்குப் பதிவு இல்லாதவர்';

  @override
  String get searchHint => 'பெயர் அல்லது சேர்க்கை எண்';

  @override
  String get search => 'தேடு';

  @override
  String get typeTwoLetters =>
      '2 அல்லது அதற்கு மேற்பட்ட எழுத்துகளைத் தட்டச்சு செய்யவும்.';

  @override
  String get searchNeedsSignal =>
      'தேட சிக்னல் தேவை. சிக்னல் கிடைத்ததும் மீண்டும் முயலவும்.';

  @override
  String get noStudentFound => 'மாணவர் யாரும் கிடைக்கவில்லை.';

  @override
  String onTrip(String trip, String vehicle) {
    return '$trip · $vehicle-இல்';
  }

  @override
  String get theirStop => 'அவர்களின் நிறுத்தம்';

  @override
  String get chooseStop => 'அவர்களின் நிறுத்தத்தைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get whyRides => 'இவர் ஏன் இந்தப் பேருந்தில் பயணிக்கிறார்?';

  @override
  String get chooseWhy => 'காரணத்தைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get writeWhy => 'காரணத்தை எழுதவும்.';

  @override
  String get onBusNow => 'இப்போது பேருந்தில்';

  @override
  String get saveRider => 'பயணியைச் சேர்';

  @override
  String get riderAdded =>
      'சேர்க்கப்பட்டது. சிக்னல் கிடைத்ததும் அலுவலகத்துக்குச் செல்லும்.';

  @override
  String get changeStudent => 'மாற்று';

  @override
  String get xrOwnBusBreakdown => 'சொந்தப் பேருந்து பழுது';

  @override
  String get xrMissedOwnBus => 'சொந்தப் பேருந்தைத் தவறவிட்டார்';

  @override
  String get xrParentRequest => 'பெற்றோர் கேட்டனர்';

  @override
  String get xrSchoolEvent => 'பள்ளி நிகழ்ச்சி';

  @override
  String get xrEmergency => 'அவசரம்';

  @override
  String get xrOther => 'மற்றவை';

  @override
  String stillOnBusNames(String names) {
    return 'இன்னும் பேருந்தில் இருப்பதாகக் குறிக்கப்பட்டவர்கள்: $names. முதலில் பயணிகள் பகுதியில் அவர்களைக் குறிக்கவும்.';
  }

  @override
  String labelMark(String what, String who, String trip) {
    return '$what · $who · $trip';
  }

  @override
  String labelMarkMany(String what, int count, String trip) {
    return '$what · $count பயணிகள் · $trip';
  }

  @override
  String labelArrive(String stop, String trip) {
    return 'வந்தடைந்தது · $stop · $trip';
  }

  @override
  String labelAddRider(String who, String trip) {
    return 'பயணி சேர்ப்பு · $who · $trip';
  }

  @override
  String get navRecords => 'என் பணி';

  @override
  String get recordsTitle => 'என் பணி';

  @override
  String recordsAsOf(String time) {
    return 'சிக்னல் இல்லை: $time நிலவரப்படி.';
  }

  @override
  String get recordsNever =>
      'இன்னும் சிக்னல் இல்லை: சிக்னல் கிடைத்ததும் இது நிரம்பும்.';

  @override
  String waitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count அலுவலகத்துக்காகக் காத்திருக்கின்றன',
      one: '1 அலுவலகத்துக்காகக் காத்திருக்கிறது',
    );
    return '$_temp0';
  }

  @override
  String get nothingYet => 'இன்னும் எதுவும் இல்லை';

  @override
  String get openProblems => 'ஏற்கப்படவில்லை';

  @override
  String get send => 'அனுப்பு';

  @override
  String get change => 'மாற்று';

  @override
  String get fromLabel => 'முதல்';

  @override
  String get toLabel => 'வரை';

  @override
  String get dateLabel => 'தேதி';

  @override
  String get vehicleLabel => 'வாகனம்';

  @override
  String get chooseVehicle => 'வாகனத்தைத் தேர்ந்தெடுக்கவும்.';

  @override
  String officeSays(String text) {
    return 'அலுவலகம்: $text';
  }

  @override
  String get toBeforeFrom => 'கடைசி நாள் முதல் நாளுக்கு முன் உள்ளது.';

  @override
  String get withdraw => 'திரும்பப் பெறு';

  @override
  String get leaveTitle => 'விடுப்பு';

  @override
  String get applyLeave => 'விடுப்புக்கு விண்ணப்பி';

  @override
  String get halfDay => 'அரை நாள்';

  @override
  String get halfDayOneDay => 'அரை நாள் என்பது ஒரு நாள் மட்டுமே.';

  @override
  String get leaveType => 'விடுப்பு வகை';

  @override
  String get chooseLeaveType => 'விடுப்பு வகையைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get leaveReason => 'காரணம்';

  @override
  String get leaveCasual => 'தற்செயல் விடுப்பு';

  @override
  String get leaveSick => 'உடல்நலக் குறைவு';

  @override
  String get leaveEarned => 'ஈட்டிய விடுப்பு';

  @override
  String get leaveEmergency => 'அவசரம்';

  @override
  String get leaveOther => 'மற்றவை';

  @override
  String leaveDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count நாட்கள்',
      one: '1 நாள்',
    );
    return '$_temp0';
  }

  @override
  String get leaveApplied =>
      'விண்ணப்பிக்கப்பட்டது. அலுவலகம் முடிவு செய்யும்; இங்கே பார்க்கலாம்.';

  @override
  String get withdrawLeave => 'இந்த விடுப்பைத் திரும்பப் பெறவா?';

  @override
  String get noLeave => 'இன்னும் விடுப்பு இல்லை.';

  @override
  String get stApplied => 'அலுவலகத்துக்காகக் காத்திருக்கிறது';

  @override
  String get stApproved => 'ஒப்புதல் அளிக்கப்பட்டது';

  @override
  String get stRejected => 'நிராகரிக்கப்பட்டது';

  @override
  String get stWithdrawn => 'திரும்பப் பெறப்பட்டது';

  @override
  String get stClosed => 'முடிக்கப்பட்டது';

  @override
  String labelLeave(String from, String to) {
    return 'விடுப்பு $from – $to';
  }

  @override
  String labelLeaveCancel(String from) {
    return 'விடுப்பைத் திரும்பப் பெறு $from';
  }

  @override
  String get fuelTitle => 'எரிபொருள்';

  @override
  String get addFuel => 'எரிபொருளைச் சேர்';

  @override
  String get litres => 'லிட்டர்';

  @override
  String get rateLabel => 'லிட்டருக்கு விலை (₹)';

  @override
  String get fuelAmount => 'செலுத்திய தொகை (₹)';

  @override
  String amountMismatch(String expected) {
    return 'லிட்டர் × விலை = $expected. தொகையைச் சரிபார்க்கவும்.';
  }

  @override
  String get litresInvalid => 'லிட்டரை உள்ளிடவும்.';

  @override
  String get fuelStation => 'எரிபொருள் நிலையம்';

  @override
  String get fullTank => 'டேங்க் முழுவதும் நிரப்பப்பட்டது';

  @override
  String get payFuelCard => 'எரிபொருள் கார்டு';

  @override
  String get fuelSaved => 'சேமிக்கப்பட்டது. அலுவலகம் சரிபார்க்கும்.';

  @override
  String get noFuel => 'இன்னும் எரிபொருள் பதிவுகள் இல்லை.';

  @override
  String get vfPending => 'அலுவலகச் சரிபார்ப்புக்குக் காத்திருக்கிறது';

  @override
  String get vfVerified => 'சரிபார்க்கப்பட்டது';

  @override
  String get vfRejected => 'நிராகரிக்கப்பட்டது';

  @override
  String labelFuel(String litres, String vehicle) {
    return 'எரிபொருள் $litres லி · $vehicle';
  }

  @override
  String get serviceTitle => 'வாகனப் பராமரிப்பு';

  @override
  String get reportProblem => 'பிரச்சனையைத் தெரிவி';

  @override
  String get recordService => 'சர்வீஸைப் பதிவு செய்';

  @override
  String get serviceKind => 'வகை';

  @override
  String get svcPeriodic => 'வழக்கமான சர்வீஸ்';

  @override
  String get svcRepair => 'பழுதுநீக்கம்';

  @override
  String get svcTyre => 'டயர்';

  @override
  String get svcBattery => 'பேட்டரி';

  @override
  String get svcAccident => 'விபத்து';

  @override
  String get svcOther => 'மற்றவை';

  @override
  String get serviceDate => 'செய்த தேதி';

  @override
  String get workshop => 'பணிமனை';

  @override
  String get nextDueDate => 'அடுத்த சர்வீஸ் தேதி';

  @override
  String get nextDueKm => 'அடுத்த சர்வீஸ் (கி.மீ)';

  @override
  String get downtimeDays => 'சாலையில் இல்லாத நாட்கள்';

  @override
  String get problemPhoto => 'புகைப்படம்';

  @override
  String get serviceAmount => 'தொகை (₹)';

  @override
  String get ssReported => 'தெரிவிக்கப்பட்டது';

  @override
  String get ssInWorkshop => 'பணிமனையில்';

  @override
  String get ssCompleted => 'முடிந்தது';

  @override
  String get ssCancelled => 'ரத்து செய்யப்பட்டது';

  @override
  String get toWorkshop => 'பணிமனையில்';

  @override
  String readyBy(String date) {
    return '$date-க்குள் தயாராகும்';
  }

  @override
  String get expectedReady => 'தயாராகும் தேதி';

  @override
  String get markDone => 'முடிந்தது';

  @override
  String get cancelIt => 'ரத்து செய்';

  @override
  String get serviceSaved => 'சேமிக்கப்பட்டது. அலுவலகம் சரிபார்க்கும்.';

  @override
  String get noServices => 'இன்னும் எதுவும் தெரிவிக்கப்படவில்லை.';

  @override
  String get followUp => 'தொடர் நடவடிக்கை';

  @override
  String labelServiceReport(String vehicle) {
    return 'பிரச்சனை · $vehicle';
  }

  @override
  String labelServiceRecord(String vehicle) {
    return 'சர்வீஸ் · $vehicle';
  }

  @override
  String labelServiceUpdate(String what, String vehicle) {
    return '$what · $vehicle';
  }

  @override
  String get vcTitle => 'மாற்று வாகனம்';

  @override
  String get askVehicle => 'வேறு வாகனம் கேள்';

  @override
  String get vcVehicle => 'எந்தப் பேருந்து சாலையில் இல்லை?';

  @override
  String get vcTrips =>
      'எந்தப் பயணங்கள் (எதுவும் தேர்ந்தெடுக்கவில்லை என்றால்: அனைத்தும்)';

  @override
  String get vcReason => 'காரணம்';

  @override
  String get vcrService => 'சர்வீஸ்';

  @override
  String get vcrBreakdown => 'பழுது';

  @override
  String get vcrAccident => 'விபத்து';

  @override
  String get vcrDocExpired => 'ஆவணங்கள் காலாவதி';

  @override
  String get vcrNoDriver => 'ஓட்டுநர் இல்லை';

  @override
  String get vcrOther => 'மற்றவை';

  @override
  String vcRuns(String vehicle) {
    return '$vehicle பதிலாக ஓடும்';
  }

  @override
  String vcTripsChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பயணங்கள் மாற்றப்பட்டன',
      one: '1 பயணம் மாற்றப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String get noVehicleChanges => 'இன்னும் கோரிக்கைகள் இல்லை.';

  @override
  String get vcSaved => 'அலுவலகத்துக்கு அனுப்பப்பட்டது.';

  @override
  String get vcTooLong => 'ஒரே நேரத்தில் அதிகபட்சம் 31 நாட்கள்.';

  @override
  String get withdrawRequest => 'இந்தக் கோரிக்கையைத் திரும்பப் பெறவா?';

  @override
  String labelVehicleChange(String vehicle, String from) {
    return '$vehicle-க்கு மாற்று · $from';
  }

  @override
  String labelVehicleChangeCancel(String vehicle) {
    return 'கோரிக்கையைத் திரும்பப் பெறு · $vehicle';
  }

  @override
  String get monthTitle => 'என் மாதம்';

  @override
  String kmDriven(String km) {
    return '$km கி.மீ ஓட்டப்பட்டது';
  }

  @override
  String tripsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பயணங்கள் முடிந்தன',
      one: '1 பயணம் முடிந்தது',
    );
    return '$_temp0';
  }

  @override
  String get kmByMonth => 'மாதவாரியாக';

  @override
  String get monthTrips => 'பயணங்கள்';

  @override
  String get myExpenses => 'என் செலவுகள்';

  @override
  String get myDocuments => 'என் ஆவணங்கள்';

  @override
  String docExpires(String date, int days) {
    return '$date அன்று காலாவதி · இன்னும் $days நாட்கள்';
  }

  @override
  String docExpired(String date) {
    return '$date அன்று காலாவதியானது';
  }

  @override
  String get historyOffline =>
      'சிக்னல் இல்லை: முன்பு சேமித்த நகல் காட்டப்படுகிறது.';

  @override
  String get historyNone => 'முதல் முறை இதற்குச் சிக்னல் தேவை.';

  @override
  String get noTripsMonth => 'இந்த மாதம் பயணங்கள் இல்லை.';

  @override
  String get docPsvBadge => 'PSV பேட்ஜ்';

  @override
  String get docLicence => 'ஓட்டுநர் உரிமம்';

  @override
  String get docMedical => 'மருத்துவத் தகுதிச் சான்று';

  @override
  String get docPolice => 'காவல் சரிபார்ப்பு';

  @override
  String get docIdProof => 'அடையாளச் சான்று';

  @override
  String get docTraining => 'பயிற்சி';

  @override
  String get docOther => 'ஆவணம்';

  @override
  String alternateToday(String vehicle, String usual) {
    return 'இன்று மாற்று வாகனம்: $usual-க்குப் பதிலாக $vehicle ஓடுகிறது';
  }

  @override
  String gpsNoticeTitle(String bus) {
    return '$bus பேருந்து பின்தொடரப்படுகிறது';
  }

  @override
  String get gpsNoticeText =>
      'பயணம் முடியும் வரை பேருந்து எங்கே உள்ளது என்று பெற்றோரும் அலுவலகமும் பார்ப்பார்கள்.';

  @override
  String get gpsOn => 'பேருந்தின் இருப்பிடம் பகிரப்படுகிறது';

  @override
  String get gpsLocationOff =>
      'இருப்பிடம் (Location) அணைக்கப்பட்டுள்ளது: பெற்றோரும் அலுவலகமும் பேருந்தைப் பார்க்க முடியாது.';

  @override
  String get gpsNotAllowed =>
      'செயலிக்கு இருப்பிட அனுமதி இல்லை: பெற்றோரும் அலுவலகமும் பேருந்தைப் பார்க்க முடியாது.';

  @override
  String get gpsTurnOn => 'இயக்கு';

  @override
  String get gpsAllow => 'அனுமதி';

  @override
  String get noticeLeaveApproved => 'விடுப்புக்கு ஒப்புதல்';

  @override
  String get noticeLeaveRejected => 'விடுப்புக்கு ஒப்புதல் இல்லை';

  @override
  String get noticeFuelRejected => 'எரிபொருள் பதிவு ஏற்கப்படவில்லை';

  @override
  String get noticeServiceRejected => 'சர்வீஸ் பதிவு ஏற்கப்படவில்லை';

  @override
  String get noticeVehicleApproved => 'மாற்று வாகனத்துக்கு ஒப்புதல்';

  @override
  String get noticeVehicleRejected => 'மாற்று வாகனத்துக்கு ஒப்புதல் இல்லை';

  @override
  String get noticeExpenseApproved => 'செலவுக்கு ஒப்புதல்';

  @override
  String get noticeExpenseRejected => 'செலவுக்கு ஒப்புதல் இல்லை';

  @override
  String get noticeExpensePaid => 'செலவுத் தொகை திருப்பிச் செலுத்தப்பட்டது';

  @override
  String noticeRunsInstead(String bus, String usual) {
    return '$usual-க்குப் பதிலாக $bus ஓடும்.';
  }

  @override
  String noticeTripVehicle(String trip) {
    return '$trip-க்கு வேறு பேருந்து';
  }

  @override
  String noticeTripCancelled(String trip) {
    return '$trip பயணம் ரத்து';
  }

  @override
  String get language => 'மொழி';

  @override
  String get updateCheck => 'புதுப்பிப்பைச் சரிபார்';

  @override
  String get updateNone => 'உங்களிடம் சமீபத்திய பதிப்பு உள்ளது.';

  @override
  String get updateTitle => 'புதிய பதிப்பு';

  @override
  String updateReady(String version) {
    return 'பதிப்பு $version நிறுவத் தயார்.';
  }

  @override
  String updateDownloading(int percent) {
    return 'பதிவிறக்குகிறது… $percent%';
  }

  @override
  String get updateLater => 'பிறகு';

  @override
  String get updateNow => 'இப்போது புதுப்பி';

  @override
  String get updateFailed => 'புதுப்பிப்பை நிறுவ முடியவில்லை.';

  @override
  String get stTakenBack => 'அலுவலகம் திரும்பப் பெற்றது';

  @override
  String get noticeLeaveTakenBack => 'அலுவலகம் விடுப்பைத் திரும்பப் பெற்றது';
}
