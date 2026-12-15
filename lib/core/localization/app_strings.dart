import 'app_format.dart';
import 'app_language_controller.dart';

/// Every user-facing text, English and Arabic.
class AppStrings {
  AppStrings._();

  static bool get _ar => AppLanguageController.instance.isArabic;
  static String _n(Object v) => AppFormat.n(v);

  // ---------- Brand / auth ----------
  // The brand name lives only here: change the spelling (Hader/Hadir) once.
  static const String brandEn = 'Hader';
  static const String brandAr = 'حاضر';
  static String get appName => _ar ? brandAr : brandEn;
  static String get slogan =>
      _ar ? 'كن هناك، وسجّل حضورك.' : 'Be there. Check in.';
  static String get tagline => _ar
      ? 'سجّل حضورك، تابع شهرك واطلب إجازتك، كل ذلك في مكان واحد.'
      : 'Check in, track your month and request leave, all in one place.';
  static String get signIn => _ar ? 'تسجيل الدخول' : 'Sign in';
  static String get adminSignIn => _ar ? 'دخول المسؤول' : 'Admin sign in';
  static String get adminsUseSecond => _ar
      ? 'يستخدم المسؤولون الزر الثاني بحساب مسؤول.'
      : 'Admins use the second button with an admin account.';
  static String get welcomeBack => _ar ? 'مرحبًا بعودتك' : 'Welcome back';
  static String get signInSubtitle => _ar
      ? 'سجّل الدخول إلى $appName ببريد العمل.'
      : 'Sign in to $appName with your work email.';
  static String get adminConsole => _ar ? 'لوحة المسؤول' : 'Admin console';
  static String get adminSubtitle => _ar
      ? 'أدر الحضور وطلبات الإجازة وفريقك.'
      : 'Manage attendance, leave requests and your team.';
  static String get signInAsAdmin => _ar ? 'الدخول كمسؤول' : 'Sign in as admin';
  static String get areYouAdmin => _ar ? 'هل أنت مسؤول؟' : 'Are you an admin?';
  static String get notAnAdmin => _ar ? 'لست مسؤولًا؟' : 'Not an admin?';
  static String get employeeSignIn =>
      _ar ? 'دخول الموظفين' : 'Employee sign in';
  static String get footer => '$appName · Pro Gineous';
  static String get emailAddress => _ar ? 'البريد الإلكتروني' : 'Email address';
  static String get emailHint => 'name@company.com';
  static String get password => _ar ? 'كلمة المرور' : 'Password';
  static String get passwordHint =>
      _ar ? 'أدخل كلمة المرور' : 'Enter your password';
  static String get rememberMe => _ar ? 'تذكرني' : 'Remember me';
  static String get pleaseWait => _ar ? 'لحظة...' : 'Please wait...';
  static String get emailRequired =>
      _ar ? 'البريد الإلكتروني مطلوب' : 'Email is required';
  static String get validEmail =>
      _ar ? 'أدخل بريدًا إلكترونيًا صحيحًا' : 'Enter a valid email';
  static String get passwordMin6 => _ar
      ? 'كلمة المرور 6 أحرف على الأقل'
      : 'Password must be at least 6 characters';
  static String get loginFailedTitle =>
      _ar ? 'البريد أو كلمة المرور غير صحيحة' : 'Wrong email or password';
  static String get loginFailedBody => _ar
      ? 'راجع بياناتك وحاول مرة أخرى.'
      : 'Check your details and try again.';
  static String get noConnectionTitle =>
      _ar ? 'لا يوجد اتصال' : 'No connection';
  static String get noConnectionBody => _ar
      ? 'تعذر الوصول إلى الخادم. تحقق من الإنترنت وأعد المحاولة.'
      : 'We could not reach the server. Check your internet and retry.';
  static String get noProfileTitle =>
      _ar ? 'الحساب غير مسجل' : 'Account not registered';
  static String get noProfileBody => _ar
      ? 'هذا الحساب غير مسجل كموظف. تواصل مع المسؤول.'
      : 'This account is not registered as an employee. Contact your admin.';
  static String get adminOnlyTitle => _ar ? 'للمسؤول فقط' : 'Admin access only';
  static String get adminOnlyBody => _ar
      ? 'هذا الحساب ليس مسؤولًا. استخدم تسجيل الدخول العادي.'
      : 'This account is not an admin. Use the normal Sign in instead.';
  static String get goToSignIn =>
      _ar ? 'الذهاب لتسجيل الدخول' : 'Go to Sign in';
  static String get back => _ar ? 'رجوع' : 'Back';

  // ---------- Navigation ----------
  static String get home => _ar ? 'الرئيسية' : 'Home';
  static String get leaves => _ar ? 'الإجازات' : 'Leaves';
  static String get profile => _ar ? 'الملف' : 'Profile';
  static String get logout => _ar ? 'تسجيل الخروج' : 'Log out';
  static String get logoutQuestion => _ar ? 'تسجيل الخروج؟' : 'Log out?';
  static String get logoutBody => _ar
      ? 'ستحتاج إلى تسجيل الدخول مرة أخرى.'
      : 'You will need to sign in again.';
  static String get notificationsOn =>
      _ar ? 'تنبيه الاستراحة مفعل' : 'Break alert on';
  static String get notificationsOff =>
      _ar ? 'تنبيه الاستراحة متوقف' : 'Break alert off';

  // ---------- Home ----------
  static String get findingLocation =>
      _ar ? 'جارٍ تحديد موقعك...' : 'Finding your location...';
  static String get findingLocationBody => _ar
      ? 'نتحقق من وجودك في المكتب.'
      : 'Checking that you are at the office.';
  static String get insideArea => _ar ? 'داخل نطاق العمل' : 'Inside work area';
  static String insideAreaBody(String d, String r) =>
      _ar ? '$d من المكتب · الحد $r' : '$d from the office · limit $r';
  static String get outsideArea =>
      _ar ? 'خارج نطاق العمل' : 'Outside work area';
  static String outsideAreaBody(String d, String r) => _ar
      ? 'أنت على بعد $d. اقترب لمسافة $r من المكتب لتسجيل الحضور.'
      : 'You are $d away. Get within $r of the office to check in.';
  static String get locationOff => _ar ? 'الموقع متوقف' : 'Location is off';
  static String get locationOffBody => _ar
      ? 'شغّل الموقع (GPS) لنتحقق من وجودك في المكتب.'
      : 'Turn on location (GPS) so we can verify you are at the office.';
  static String get turnOnLocation => _ar ? 'تشغيل الموقع' : 'Turn on location';
  static String get permissionDenied =>
      _ar ? 'إذن الموقع مرفوض' : 'Location permission denied';
  static String get permissionDeniedBody => _ar
      ? 'اسمح لـ $appName بالوصول إلى الموقع من إعدادات الهاتف.'
      : 'Allow location access for $appName in your phone settings.';
  static String get openSettings => _ar ? 'فتح الإعدادات' : 'Open settings';
  static String get fakeGps => _ar ? 'تم كشف موقع مزيف' : 'Fake GPS detected';
  static String get fakeGpsBody => _ar
      ? 'تطبيقات الموقع المزيف غير مسموحة. أوقفها وحاول مرة أخرى.'
      : 'Mock location apps are not allowed. Turn it off and try again.';
  static String get officeNotSet =>
      _ar ? 'لم يحدد موقع المكتب' : 'Office location not set';
  static String get officeNotSetBody => _ar
      ? 'لم يحدد المسؤول موقع المكتب بعد. اطلب منه تحديده.'
      : 'Your admin has not set the office location yet. Ask them to set it.';
  static String get checkIn => _ar ? 'تسجيل الحضور' : 'Check in';
  static String get checkOut => _ar ? 'تسجيل الانصراف' : 'Check out';
  static String get checking => _ar ? 'جارٍ التحقق...' : 'Checking...';
  static String get hintVerifyFirst => _ar
      ? 'يتم التحقق من موقعك أولًا، ثم يُحفظ حضورك.'
      : 'Your location is verified first, then your check-in is saved.';
  static String get hintBlocked => _ar
      ? 'لا يمكن تسجيل الحضور خارج نطاق العمل.'
      : 'Check-in is unavailable outside the work area.';
  static String hintCheckedIn(String t) => _ar
      ? 'سجلت حضورك الساعة $t. اضغط تسجيل الانصراف عند الانتهاء.'
      : 'Checked in at $t. Tap Check out when you finish.';
  static String hintDone(String a, String b) =>
      _ar ? 'انتهى دوامك: $a ← $b' : 'Shift done: $a → $b';
  static String get timeWorked => _ar ? 'وقت العمل' : 'Time worked';
  static String get notStarted => _ar ? 'لم يبدأ' : 'Not started';
  static String get shiftRunning => _ar ? 'الدوام جارٍ' : 'Shift running';
  static String get shiftDone => _ar ? 'انتهى الدوام' : 'Shift done';
  static String get shiftNotStarted =>
      _ar ? 'لم يبدأ الدوام بعد' : 'Shift not started yet';
  static String shiftPercent(int p) =>
      _ar ? '${_n(p)}٪ من الدوام' : '$p% of the shift';
  static String get eightHourShift => _ar ? 'دوام ٨ ساعات' : '8h shift';
  static String get workHours => _ar ? 'ساعات العمل' : 'Work hours';
  static String get breakLabel => _ar ? 'الاستراحة' : 'Break';
  static String get todaysTimeline => _ar ? 'سجل اليوم' : "Today's timeline";
  static String doneOf(int a, int b) =>
      _ar ? '${_n(a)} من ${_n(b)} مكتمل' : '$a of $b done';
  static String get notYet => _ar ? 'ليس بعد' : 'Not yet';
  static String get onTime => _ar ? 'في الموعد' : 'On time';

  /// "Late 7 min" under an hour, "Late 3h 54m" after.
  static String lateBy(int min) {
    if (min < 60) return _ar ? 'متأخر ${_n(min)} د' : 'Late $min min';
    final String m = (min % 60).toString().padLeft(2, '0');
    return _ar
        ? 'متأخر ${_n(min ~/ 60)}س ${_n(m)}د'
        : 'Late ${min ~/ 60}h ${m}m';
  }

  static String get breakSub => _ar ? 'استراحة يومية' : 'Daily break';
  static String get finished => _ar ? 'انتهى' : 'Finished';
  static String get checkInSaved => _ar ? 'تم تسجيل الحضور' : 'Check-in saved';
  static String youCheckedInAt(String t) =>
      _ar ? 'سجلت حضورك الساعة $t.' : 'You checked in at $t.';
  static String get checkOutSaved =>
      _ar ? 'تم تسجيل الانصراف' : 'Check-out saved';
  static String youCheckedOutAt(String t) =>
      _ar ? 'سجلت انصرافك الساعة $t.' : 'You checked out at $t.';
  static String get cannotCheckIn =>
      _ar ? 'لا يمكن تسجيل الحضور' : 'Cannot check in';
  static String get saveFailed => _ar ? 'تعذر الحفظ' : 'Could not save';
  static String get checkConnection => _ar
      ? 'تحقق من الاتصال وحاول مرة أخرى.'
      : 'Check your connection and try again.';
  static String get notifMuted => _ar ? 'تم إيقاف التنبيه' : 'Alert muted';
  static String get notifEnabled =>
      _ar ? 'تم تفعيل تنبيه الاستراحة' : 'Break alert on';
  static String get notifEnabledSub => _ar
      ? 'يصل التنبيه في أيام العمل الساعة ٣:٠٠ م.'
      : 'It arrives on workdays at 3:00 PM.';
  static String get notifDenied =>
      _ar ? 'إذن الإشعارات مرفوض' : 'Notifications not allowed';
  static String get notifDeniedSub => _ar
      ? 'اسمح بالإشعارات من إعدادات الهاتف.'
      : 'Allow notifications in your phone settings.';
  static String get notifFailed =>
      _ar ? 'تعذر تفعيل التنبيه' : 'Could not turn on the alert';

  // ---------- Leaves ----------
  static String get sickLeave => _ar ? 'الإجازة المرضية' : 'Sick leave';
  static String requestsCount(int c) =>
      _ar ? '${_n(c)} طلب' : '$c request${c == 1 ? '' : 's'}';
  static String get notFeelingWell =>
      _ar ? 'لست على ما يرام؟' : 'Not feeling well?';
  static String get sendInTaps =>
      _ar ? 'أرسل طلبًا بضغطات قليلة.' : 'Send a request in a few taps.';
  static String get newSickLeaveRequest =>
      _ar ? 'طلب إجازة مرضية جديد' : 'New sick leave request';
  static String get myRequests => _ar ? 'طلباتي' : 'My requests';
  static String get pending => _ar ? 'قيد المراجعة' : 'Pending';
  static String get accepted => _ar ? 'مقبول' : 'Accepted';
  static String get rejected => _ar ? 'مرفوض' : 'Rejected';
  static String days(int d) => _ar
      ? (d == 1 ? 'يوم واحد' : (d == 2 ? 'يومان' : '${_n(d)} أيام'))
      : '$d day${d == 1 ? '' : 's'}';
  static String submittedAt(String t) => _ar ? 'أُرسل $t' : 'Submitted $t';
  static String get noLeaveTitle =>
      _ar ? 'لا توجد طلبات إجازة بعد' : 'No leave requests yet';
  static String get noLeaveBody => _ar
      ? 'ستظهر طلباتك هنا مع حالتها.'
      : 'Requests you send will appear here with their status.';
  static String get leaveRequestSent =>
      _ar ? 'تم إرسال الطلب' : 'Leave request sent';
  static String get leaveRequestSentSub =>
      _ar ? 'سيراجع المسؤول طلبك.' : 'Your admin will review it.';
  static String get sickLeaveRequest =>
      _ar ? 'طلب إجازة مرضية' : 'Sick leave request';
  static String get tellUsHowLong =>
      _ar ? 'أخبرنا بالمدة والسبب.' : 'Tell us how long and why.';
  static String get numberOfDays => _ar ? 'عدد الأيام' : 'Number of days';
  static String get daysRange =>
      _ar ? 'من ١ إلى ٦٠ يومًا' : 'Between 1 and 60 days';
  static String get enterValidDays =>
      _ar ? 'أدخل عددًا من ١ إلى ٦٠' : 'Enter a number from 1 to 60';
  static String get reasonLabel => _ar ? 'السبب' : 'Reason';
  static String get reasonHint =>
      _ar ? 'مثال: حمى وصداع' : 'For example: fever and headache';
  static String get enterReason => _ar ? 'اكتب السبب' : 'Write the reason';
  static String get submit => _ar ? 'إرسال' : 'Submit';
  static String get cancel => _ar ? 'إلغاء' : 'Cancel';
  static String get continueText => _ar ? 'متابعة' : 'Continue';

  // ---------- Profile ----------
  static String get darkMode => _ar ? 'الوضع الداكن' : 'Dark mode';
  static String get on => _ar ? 'مفعل' : 'On';
  static String get off => _ar ? 'متوقف' : 'Off';
  static String get language => _ar ? 'اللغة' : 'Language';
  static String get monthlyRecord => _ar ? 'السجل الشهري' : 'Monthly record';
  static String get previousMonth => _ar ? 'الشهر السابق' : 'Previous month';
  static String get nextMonth => _ar ? 'الشهر التالي' : 'Next month';
  static String get present => _ar ? 'حضور' : 'Present';
  static String get absent => _ar ? 'غياب' : 'Absent';
  static String get late => _ar ? 'تأخير' : 'Late';
  static String get dailyRecord => _ar ? 'السجل اليومي' : 'Daily record';
  static String get newestFirst => _ar ? 'الأحدث أولًا' : 'Newest first';
  static String get oldestFirst => _ar ? 'الأقدم أولًا' : 'Oldest first';
  static String get inProgress => _ar ? 'جارٍ' : 'In progress';
  static String get noCheckOut => _ar ? 'لم يسجل انصراف' : 'No check-out';
  static String get noBreak => _ar ? 'بدون استراحة' : 'No break';
  static String get noCheckIn => _ar ? 'لم يسجل حضور' : 'No check-in';
  static String get weekend => _ar ? 'عطلة نهاية الأسبوع' : 'Weekend';
  static String get dayOff => _ar ? 'يوم عطلة' : 'Day off';
  static String get noDaysYet =>
      _ar ? 'لا توجد أيام في هذا الشهر بعد.' : 'No days in this month yet.';
  static String get chooseLanguage => _ar ? 'اختر اللغة' : 'Choose language';
  static String get deviceLanguage => _ar ? 'لغة الجهاز' : 'Device language';
  static String get followsPhone =>
      _ar ? 'تتبع إعدادات الهاتف' : 'Follows your phone settings';

  // ---------- Admin ----------
  static String get dashboard => _ar ? 'لوحة التحكم' : 'Dashboard';
  static String get today => _ar ? 'اليوم' : 'Today';
  static String get requests => _ar ? 'الطلبات' : 'Requests';
  static String get team => _ar ? 'الفريق' : 'Team';
  static String needReview(int c) => _ar
      ? '${_n(c)} ${c == 1 ? 'طلب يحتاج' : 'طلبات تحتاج'} مراجعة'
      : '$c leave request${c == 1 ? ' needs' : 's need'} review';
  static String get waitingDecision =>
      _ar ? 'بانتظار قرارك' : 'Waiting for your decision';
  static String get review => _ar ? 'مراجعة' : 'Review';
  static String get notIn => _ar ? 'لم يحضر' : 'Not in';
  static String get todaysAttendance =>
      _ar ? 'حضور اليوم' : "Today's attendance";
  static String get hasNotCheckedIn =>
      _ar ? 'لم يسجل حضوره' : 'Has not checked in';
  static String inAt(String t) => _ar ? 'دخول $t' : 'In $t';
  static String outAt(String t) => _ar ? 'خروج $t' : 'Out $t';
  static String get noStaffYet =>
      _ar ? 'أضف موظفين من تبويب الفريق.' : 'Add employees from the Team tab.';
  static String get searchHint =>
      _ar ? 'ابحث بالاسم أو السبب' : 'Search name or reason';
  static String get sortLabel => _ar ? 'ترتيب' : 'Sort';
  static String get all => _ar ? 'الكل' : 'All';
  static String get acceptAll => _ar ? 'قبول الكل' : 'Accept all';
  static String get rejectAll => _ar ? 'رفض الكل' : 'Reject all';
  static String get accept => _ar ? 'قبول' : 'Accept';
  static String get reject => _ar ? 'رفض' : 'Reject';
  static String get noPendingRequests =>
      _ar ? 'لا توجد طلبات قيد المراجعة' : 'No pending requests';
  static String allUpdated(int c) =>
      _ar ? 'تم تحديث ${_n(c)} طلب' : '$c request${c == 1 ? '' : 's'} updated';
  static String get noRequestsTitle => _ar ? 'لا توجد طلبات' : 'No requests';
  static String get noRequestsBody => _ar
      ? 'ستظهر طلبات الإجازة هنا عند إرسالها.'
      : 'Leave requests appear here when employees send them.';
  static String get officeArea =>
      _ar ? 'نطاق الحضور في المكتب' : 'Office check-in area';
  static String officeRadiusInfo(int r) => _ar
      ? 'نطاق ${_n(r)} م حول النقطة المحفوظة'
      : 'Radius $r m around the saved point';
  static String get officeNotSetYet => _ar
      ? 'لم يحدد بعد. لن يتمكن أحد من تسجيل الحضور.'
      : 'Not set yet. Nobody can check in until you set it.';
  static String get setOfficeHere =>
      _ar ? 'تحديد المكتب هنا' : 'Set office here';
  static String get setOfficeBody => _ar
      ? 'يصبح موقعك الحالي مركز المكتب. يمكن للموظفين تسجيل الحضور داخل النطاق أدناه.'
      : 'Your current GPS position becomes the office center. Employees can check in within the radius below.';
  static String get radiusLabel =>
      _ar ? 'نطاق الحضور (بالمتر)' : 'Check-in radius (meters)';
  static String get radiusRange =>
      _ar ? 'بين ٢٠ و٥٠٠٠ م' : 'Between 20 and 5000 m';
  static String get officeSaved =>
      _ar ? 'تم حفظ موقع المكتب' : 'Office location saved';
  static String officeSavedBody(int r) => _ar
      ? 'يمكن للموظفين الآن تسجيل الحضور ضمن ${_n(r)} م.'
      : 'Employees can now check in within $r m.';
  static String get locationUnavailable =>
      _ar ? 'الموقع غير متاح' : 'Location unavailable';
  static String get locationUnavailableBody => _ar
      ? 'شغّل GPS وحاول مرة أخرى لتحديد المكتب هنا.'
      : 'Turn on GPS and try again to set the office here.';
  static String teamCount(int c) => _ar ? 'الفريق · ${_n(c)}' : 'Team · $c';
  static String get add => _ar ? 'إضافة' : 'Add';
  static String get you => _ar ? 'أنت' : 'You';
  static String deleteName(String n) => _ar ? 'حذف $n؟' : 'Delete $n?';
  static String get deleteBody => _ar
      ? 'يبقى سجل حضوره، لكنه لن يتمكن من تسجيل الدخول.'
      : 'Their attendance history stays, but they can no longer sign in.';
  static String get delete => _ar ? 'حذف' : 'Delete';
  static String get deleteEmployee => _ar ? 'حذف الموظف' : 'Delete employee';
  static String get addEmployee => _ar ? 'إضافة موظف' : 'Add employee';
  static String get fullName => _ar ? 'الاسم الكامل' : 'Full name';
  static String get jobTitle => _ar ? 'المسمى الوظيفي' : 'Job title';
  static String get email => _ar ? 'البريد الإلكتروني' : 'Email';
  static String get tempPassword =>
      _ar ? 'كلمة مرور مؤقتة' : 'Temporary password';
  static String get atLeast6 =>
      _ar ? '٦ أحرف على الأقل' : 'At least 6 characters';
  static String get requiredField => _ar ? 'مطلوب' : 'Required';
  static String get emailInUse =>
      _ar ? 'هذا البريد مستخدم بالفعل.' : 'This email is already in use.';
  static String get employeeAdded =>
      _ar ? 'تمت إضافة الموظف' : 'Employee added';
  static String get employeeAddedBody => _ar
      ? 'يمكنه تسجيل الدخول بكلمة المرور المؤقتة.'
      : 'They can sign in with the temporary password.';

  // ---------- Notifications ----------
  static String get breakStartedTitle =>
      _ar ? 'بدأت الاستراحة' : 'Break started';
  static String breakStartedBody(int h, int m) {
    final String t = AppFormat.time(DateTime(2000, 1, 1, h, m));
    return _ar
        ? 'الساعة $t. بدأت استراحتك.'
        : 'It is $t. Your break has started.';
  }

  static String get leaveAcceptedTitle =>
      _ar ? 'تم قبول طلب الإجازة' : 'Leave request accepted';
  static String get leaveRejectedTitle =>
      _ar ? 'تم رفض طلب الإجازة' : 'Leave request rejected';
  static String leaveDecisionBody(int d) => _ar
      ? 'طلبك لمدة ${days(d)} تمت مراجعته.'
      : 'Your ${days(d)} request was reviewed.';

  // ---------- Password ----------
  static String get forgotPassword =>
      _ar ? 'نسيت كلمة المرور؟' : 'Forgot password?';
  static String get forgotTitle =>
      _ar ? 'إعادة تعيين كلمة المرور' : 'Reset password';
  static String get forgotBody => _ar
      ? 'أدخل بريد العمل. يصل الطلب إلى المسؤول، وبعد موافقته يُرسل رابط إعادة التعيين إلى بريدك.'
      : 'Enter your work email. The request goes to your admin; once they approve, a reset link is sent to your email.';
  static String get sendRequest => _ar ? 'إرسال الطلب' : 'Send request';
  static String get resetRequestSent =>
      _ar ? 'تم إرسال الطلب إلى المسؤول' : 'Request sent to your admin';
  static String get resetRequestSentBody => _ar
      ? 'ستصلك رسالة بعد موافقته.'
      : 'You will get an email once they approve it.';
  static String get changePassword =>
      _ar ? 'تغيير كلمة المرور' : 'Change password';
  static String get changePasswordForced => _ar
      ? 'أنت تستخدم كلمة مرور مؤقتة من المسؤول. اختر كلمة مرور جديدة للمتابعة.'
      : 'You are using a temporary password from your admin. Choose a new one to continue.';
  static String get currentPassword =>
      _ar ? 'كلمة المرور الحالية' : 'Current password';
  static String get newPassword => _ar ? 'كلمة المرور الجديدة' : 'New password';
  static String get confirmPassword =>
      _ar ? 'تأكيد كلمة المرور' : 'Confirm new password';
  static String get passwordsDontMatch =>
      _ar ? 'كلمتا المرور غير متطابقتين' : 'Passwords do not match';
  static String get wrongCurrentPassword =>
      _ar ? 'كلمة المرور الحالية غير صحيحة' : 'Current password is wrong';
  static String get passwordChanged =>
      _ar ? 'تم تغيير كلمة المرور' : 'Password changed';
  static String get save => _ar ? 'حفظ' : 'Save';

  // ---------- Device lock ----------
  static String get deviceMismatchTitle =>
      _ar ? 'الحساب مرتبط بهاتف آخر' : 'Account linked to another phone';
  static String get deviceMismatchBody => _ar
      ? 'يمكن تسجيل الحضور من هاتفك فقط. اطلب من المسؤول إعادة ربط الهاتف.'
      : 'You can only use your own phone. Ask your admin to reset the phone link.';
  static String get resetPhone => _ar ? 'إعادة ربط الهاتف' : 'Reset phone';
  static String resetPhoneTitle(String n) =>
      _ar ? 'إعادة ربط هاتف $n؟' : 'Reset $n\'s phone?';
  static String get resetPhoneBody => _ar
      ? 'سيتمكن من تسجيل الدخول على هاتف جديد مرة واحدة، ثم يرتبط به.'
      : 'They can sign in once on a new phone, which then becomes their phone.';
  static String get phoneLinked => _ar ? 'هاتف مرتبط' : 'Phone linked';
  static String get phoneNotLinked => _ar ? 'لا يوجد هاتف' : 'No phone yet';
  static String get phoneReset =>
      _ar ? 'تمت إعادة ربط الهاتف' : 'Phone link reset';

  // ---------- Logout code ----------
  static String get logoutCodeTitle => _ar ? 'رمز الخروج' : 'Logout code';
  static String get logoutCodeBody => _ar
      ? 'اطلب رمز الخروج المكوّن من ٨ أرقام من المسؤول.'
      : 'Ask your admin for your 8-digit logout code.';
  static String get codeLabel => _ar ? 'الرمز' : 'Code';
  static String get enterAllDigits =>
      _ar ? 'أدخل الأرقام الثمانية' : 'Enter all 8 digits';
  static String get wrongCode => _ar
      ? 'رمز غير صحيح أو منتهي. اطلب رمزًا جديدًا من المسؤول.'
      : 'Wrong or expired code. Ask your admin for the current one.';
  static String codeExpiresIn(Duration d) {
    final int h = d.inHours, m = d.inMinutes.remainder(60);
    return _ar ? 'ينتهي بعد ${_n(h)}س ${_n(m)}د' : 'expires in ${h}h ${m}m';
  }

  // ---------- Reset requests (admin) ----------
  static String get resetRequestsTitle =>
      _ar ? 'طلبات إعادة كلمة المرور' : 'Password reset requests';
  static String get sendResetLink => _ar ? 'إرسال الرابط' : 'Send reset link';
  static String get dismiss => _ar ? 'تجاهل' : 'Dismiss';
  static String get resetLinkSent =>
      _ar ? 'تم إرسال رابط إعادة التعيين' : 'Reset link sent';
  static String resetLinkSentBody(String e) =>
      _ar ? 'أُرسل إلى $e.' : 'Sent to $e.';

  // ---------- Work rules (admin) ----------
  static String get workRules => _ar ? 'قواعد العمل' : 'Work rules';
  static String get lateAfter => _ar ? 'متأخر بعد' : 'Late after';
  static String get weekendLabel => _ar ? 'عطلة نهاية الأسبوع' : 'Weekend';
  static String get breakTimeLabel => _ar ? 'وقت الاستراحة' : 'Break time';
  static String get shiftLength => _ar ? 'مدة الدوام' : 'Shift length';
  static String hoursN(int h) => _ar ? '${_n(h)} ساعات' : '$h h';
  static String get rulesSaved =>
      _ar ? 'تم حفظ قواعد العمل' : 'Work rules saved';

  // ---------- Report (admin) ----------
  static String get monthlyReport => _ar ? 'التقرير الشهري' : 'Monthly report';
  static String get monthlyReportBody => _ar
      ? 'حضور وغياب وتأخير كل موظف كملف CSV.'
      : 'Present, absent and late per employee as a CSV file.';
  static String get exportCsv => _ar ? 'تصدير CSV' : 'Export CSV';
  static String get exportFailed =>
      _ar ? 'تعذر إنشاء التقرير' : 'Could not create the report';
}
