import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../localization/app_strings.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  // One id per possible workday (up to 7).
  static const List<int> _breakNotificationIds = <int>[
    943,
    944,
    945,
    946,
    947,
    948,
    949,
  ];
  static const String _breakChannelId = 'break_notifications';
  static const String _leaveChannelId = 'leave_decisions';
  static const int _leaveNotificationId = 9100;
  static const String _breakChannelName = 'Break Notifications';
  static const String _breakChannelDescription = 'Break start reminders';
  static const String _prefBreakEnabled = 'pref_break_notifications_enabled';
  static const String _prefPermissionGranted =
      'pref_break_notifications_permission_granted';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  Future<void>? _initializing;
  bool _notificationsSupported = true;
  String? _lastInitError;

  bool get isSupported => _notificationsSupported;
  String? get lastInitError => _lastInitError;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    if (_initializing != null) {
      await _initializing;
      return;
    }

    _initializing = _initializeInternal();
    await _initializing;
    _initializing = null;
  }

  Future<void> _initializeInternal() async {
    if (_initialized) {
      return;
    }

    tz_data.initializeTimeZones();
    try {
      final String localTimeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTimeZone));
    } on MissingPluginException {
      tz.setLocalLocation(tz.getLocation('UTC'));
    } on PlatformException {
      tz.setLocalLocation(tz.getLocation('UTC'));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      macOS: iosSettings,
    );

    try {
      await _plugin.initialize(initSettings);
      _notificationsSupported = true;
      _lastInitError = null;
      _initialized = true;
    } on MissingPluginException catch (error) {
      _notificationsSupported = false;
      _lastInitError = error.toString();
      _initialized = false;
    } on PlatformException catch (error) {
      _notificationsSupported = false;
      _lastInitError = error.toString();
      _initialized = false;
    } catch (error) {
      _notificationsSupported = false;
      _lastInitError = error.toString();
      _initialized = false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      await initialize();
      if (!_notificationsSupported) {
        return false;
      }

      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final bool? androidGranted = await androidImplementation
          ?.requestNotificationsPermission();

      final IOSFlutterLocalNotificationsPlugin? iosImplementation = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final bool? iosGranted = await iosImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      final MacOSFlutterLocalNotificationsPlugin? macOsImplementation = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      final bool? macOsGranted = await macOsImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      final bool platformGranted =
          (androidGranted ?? true) &&
          (iosGranted ?? true) &&
          (macOsGranted ?? true);
      return platformGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> areNotificationsEnabled() async {
    try {
      await initialize();
      if (!_notificationsSupported) {
        return false;
      }

      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final bool? enabled = await androidImplementation
          ?.areNotificationsEnabled();
      return enabled ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<void> scheduleDailyBreakNotification({
    int hour = 15,
    int minute = 0,
    List<int> weekendDays = const <int>[DateTime.friday, DateTime.saturday],
  }) async {
    await initialize();
    if (!_notificationsSupported) {
      return;
    }

    const NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        _breakChannelId,
        _breakChannelName,
        channelDescription: _breakChannelDescription,
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    await cancelBreakNotification();

    // One weekly notification per workday.
    final List<int> workdays = <int>[
      for (int d = DateTime.monday; d <= DateTime.sunday; d++)
        if (!weekendDays.contains(d)) d,
    ];

    for (int i = 0; i < workdays.length; i++) {
      final tz.TZDateTime nextSchedule = _nextInstanceOfWeekdayAndTime(
        workdays[i],
        hour,
        minute,
      );
      await _plugin.zonedSchedule(
        _breakNotificationIds[i],
        AppStrings.breakStartedTitle,
        AppStrings.breakStartedBody(hour, minute),
        nextSchedule,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  /// Shows right away that a sick leave request was accepted or rejected.
  Future<void> showLeaveDecision({
    required bool accepted,
    required int days,
  }) async {
    await initialize();
    if (!_notificationsSupported) {
      return;
    }
    await _plugin.show(
      _leaveNotificationId,
      accepted ? AppStrings.leaveAcceptedTitle : AppStrings.leaveRejectedTitle,
      AppStrings.leaveDecisionBody(days),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _leaveChannelId,
          'Leave requests',
          channelDescription: 'When the admin accepts or rejects a request',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> cancelBreakNotification() async {
    await initialize();
    if (!_notificationsSupported) {
      return;
    }
    for (final int id in _breakNotificationIds) {
      await _plugin.cancel(id);
    }
  }

  tz.TZDateTime _nextInstanceOfWeekdayAndTime(
    int weekday,
    int hour,
    int minute,
  ) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (scheduledDate.weekday != weekday) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }

    return scheduledDate;
  }

  Future<void> saveBreakNotificationEnabled(bool enabled) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_prefBreakEnabled, enabled);
  }

  Future<bool> loadBreakNotificationEnabled() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_prefBreakEnabled) ?? false;
  }

  Future<void> savePermissionGranted(bool granted) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_prefPermissionGranted, granted);
  }

  Future<bool> loadPermissionGranted() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_prefPermissionGranted) ?? false;
  }
}
