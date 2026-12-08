import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../network/api_client.dart';
import '../router/app_router.dart';
import 'notification_preferences.dart';

/// Cross-platform Daily Check-in notification service.
///
/// Supports Android scheduled local notifications, Windows toast + timer fallback,
/// and Web in-app/browser fallback without dart:io dependencies.
class NotificationService {
  static const int dailyCheckinNotificationId = 1001;
  static const String dailyCheckinChannelId = 'daily_checkin_reminders';
  static const String dailyCheckinChannelName = 'Daily Check-in Reminders';
  static const String dailyCheckinChannelDescription =
      'Daily reminders to complete your 3-step LungSense Wellness check-in.';

  static const String notificationTitle = 'Time for your Daily Check-in';
  static const String notificationBody =
      'Complete your 3 quick steps to update today\'s Lung Wellness Score.';

  final FlutterLocalNotificationsPlugin _plugin;
  final NotificationPreferences _preferences;
  final ApiClient _apiClient;

  bool _initialized = false;
  Timer? _fallbackTimer;
  final StreamController<String> _inAppReminderController =
      StreamController<String>.broadcast();

  /// Stream emitted when an in-app fallback reminder fires (used on Web/Windows).
  Stream<String> get onInAppReminder => _inAppReminderController.stream;

  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    required NotificationPreferences preferences,
    required ApiClient apiClient,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _preferences = preferences,
        _apiClient = apiClient;

  /// Initializes timezone database and local notification plugin.
  Future<void> init() async {
    if (_initialized) return;

    await _configureLocalTimeZone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Open LungSense',
    );

    const windowsSettings = WindowsInitializationSettings(
      appName: 'LungSense Wellness',
      appUserModelId: 'Com.DigiBiomics.LungSenseWellness',
      guid: 'a8c7b3e1-4d2f-4c9a-9e1b-7f2a6d5e8c3b',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
      windows: windowsSettings,
    );

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        // Windows uses the in-app timer fallback (avoids ATL dependency in flutter_local_notifications_windows).
        _initialized = true;
        return;
      }

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationResponse,
      );

      if (!kIsWeb) {
        final launchDetails = await _plugin.getNotificationAppLaunchDetails();
        if (launchDetails != null &&
            launchDetails.didNotificationLaunchApp &&
            launchDetails.notificationResponse != null) {
          // Defer navigation until first frame so GoRouter is mounted.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _onNotificationResponse(launchDetails.notificationResponse!);
          });
        }
      }
    } catch (_) {
      // Safe fallback if plugin is unavailable in test/unsupported environments.
    }

    _initialized = true;
  }

  Future<void> _configureLocalTimeZone() async {
    tz_data.initializeTimeZones();
    if (kIsWeb) {
      tz.setLocalLocation(tz.getLocation('UTC'));
      return;
    }
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
  }

  void _onNotificationResponse(NotificationResponse response) {
    handleNotificationTap(response.payload);
  }

  /// Navigates to `/daily-checkin` if authenticated, or `/login` otherwise.
  @visibleForTesting
  void handleNotificationTap([String? payload]) {
    final token = _apiClient.accessToken;
    final isAuthenticated = token != null && token.isNotEmpty;
    final targetRoute =
        isAuthenticated ? AppRouter.dailyCheckinPath : AppRouter.loginPath;
    AppRouter.router.go(targetRoute);
  }

  /// Requests OS notification permission where required.
  /// Returns `true` if granted or not required on the current platform.
  Future<bool> requestPermission() async {
    await init();

    if (kIsWeb) {
      try {
        final webPlugin = _plugin.resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin>();
        final granted = await webPlugin?.requestNotificationsPermission();
        // Even if browser notification permission is declined, in-app fallback works.
        return granted ?? true;
      } catch (_) {
        return true;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        if (granted != null) return granted;
      } catch (_) {}

      try {
        final status = await ph.Permission.notification.request();
        return status.isGranted;
      } catch (_) {
        return false;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      } catch (_) {
        return false;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      try {
        final macPlugin = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        final granted = await macPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      } catch (_) {
        return false;
      }
    }

    // Windows & Linux do not require runtime permission prompts for toasts.
    return true;
  }

  /// Checks whether notification permission is currently granted.
  Future<bool> hasPermission() async {
    if (kIsWeb) return true;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final enabled = await androidPlugin?.areNotificationsEnabled();
        if (enabled != null) return enabled;
      } catch (_) {}
      try {
        return await ph.Permission.notification.isGranted;
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  /// Opens the OS app settings page so the user can re-enable notifications.
  Future<bool> openNotificationSettings() async {
    if (kIsWeb) return false;
    try {
      return await ph.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  /// Computes the next scheduled [tz.TZDateTime] for [time].
  /// When [skipToday] is true (or [time] has already passed today), schedules for tomorrow.
  @visibleForTesting
  tz.TZDateTime nextScheduledDate(
    TimeOfDay time, {
    bool skipToday = false,
    tz.TZDateTime? nowOverride,
  }) {
    final now = nowOverride ?? tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (skipToday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Schedules the daily check-in reminder at [time].
  /// If [skipToday] is true, today's reminder is skipped and the next one is scheduled for tomorrow.
  Future<void> scheduleDailyReminder({
    required TimeOfDay time,
    bool skipToday = false,
  }) async {
    await init();
    await cancelDailyReminder();

    final scheduledDate = nextScheduledDate(time, skipToday: skipToday);

    const androidDetails = AndroidNotificationDetails(
      dailyCheckinChannelId,
      dailyCheckinChannelName,
      channelDescription: dailyCheckinChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const windowsDetails = WindowsNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
      windows: windowsDetails,
    );

    if (kIsWeb) {
      // Web fallback: schedule an in-app timer while the tab is open,
      // and attempt browser notification if supported.
      _scheduleInAppFallbackTimer(time: time, scheduledDate: scheduledDate);
      return;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      // On Windows, use the in-app timer fallback while the desktop app is open.
      _scheduleInAppFallbackTimer(time: time, scheduledDate: scheduledDate);
      return;
    }

    try {
      await _plugin.zonedSchedule(
        id: dailyCheckinNotificationId,
        title: notificationTitle,
        body: notificationBody,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: AppRouter.dailyCheckinPath,
      );
    } catch (_) {
      // Ignore scheduling failures on unsupported test/emulator environments.
    }
  }

  void _scheduleInAppFallbackTimer({
    required TimeOfDay time,
    required tz.TZDateTime scheduledDate,
  }) {
    _fallbackTimer?.cancel();
    final now = tz.TZDateTime.now(tz.local);
    final delay = scheduledDate.difference(now);
    if (delay.isNegative) return;

    _fallbackTimer = Timer(delay, () async {
      _inAppReminderController.add(notificationTitle);
      if (kIsWeb) {
        try {
          await _plugin.show(
            id: dailyCheckinNotificationId,
            title: notificationTitle,
            body: notificationBody,
            payload: AppRouter.dailyCheckinPath,
          );
        } catch (_) {}
      }
      // Re-schedule for tomorrow if still enabled for the current user.
      final userId = _apiClient.userId;
      if (_preferences.isEnabled(userId)) {
        await scheduleDailyReminder(time: time, skipToday: true);
      }
    });
  }

  /// Cancels the scheduled Daily Check-in reminder.
  Future<void> cancelDailyReminder() async {
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) return;
    try {
      await _plugin.cancel(id: dailyCheckinNotificationId);
    } catch (_) {}
  }

  /// Cancels all scheduled notifications (e.g., on logout).
  Future<void> cancelAll() async {
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  /// Synchronizes the scheduled reminder with the user's saved preference
  /// and today's check-in completion status (smart suppression).
  Future<void> syncDailyReminder({
    required String? userId,
    required bool completedToday,
  }) async {
    final enabled = _preferences.isEnabled(userId);
    if (!enabled) {
      await cancelDailyReminder();
      return;
    }

    final permitted = await hasPermission();
    if (!permitted) {
      await _preferences.setEnabled(userId, false);
      await cancelDailyReminder();
      return;
    }

    final time = _preferences.getReminderTime(userId);
    await scheduleDailyReminder(time: time, skipToday: completedToday);
  }

  void dispose() {
    _fallbackTimer?.cancel();
    _inAppReminderController.close();
  }
}
