import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lungsense_wellness/core/network/api_client.dart';
import 'package:lungsense_wellness/core/notifications/notification_preferences.dart';
import 'package:lungsense_wellness/core/notifications/notification_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class MockFlutterLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late Directory tempDir;
  late Box box;
  late NotificationPreferences preferences;
  late MockFlutterLocalNotificationsPlugin mockPlugin;
  late MockApiClient mockApiClient;
  late NotificationService service;

  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('UTC'));
    registerFallbackValue(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    registerFallbackValue(tz.TZDateTime.now(tz.local));
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
    registerFallbackValue(DateTimeComponents.time);
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('notif_test_');
    Hive.init(tempDir.path);
    box = await Hive.openBox('test_notif_prefs');
    preferences = NotificationPreferences(box);
    mockPlugin = MockFlutterLocalNotificationsPlugin();
    mockApiClient = MockApiClient();

    when(() => mockPlugin.initialize(
          settings: any(named: 'settings'),
          onDidReceiveNotificationResponse:
              any(named: 'onDidReceiveNotificationResponse'),
        )).thenAnswer((_) async => true);
    when(() => mockPlugin.getNotificationAppLaunchDetails())
        .thenAnswer((_) async => null);
    when(() => mockPlugin.cancel(id: any(named: 'id')))
        .thenAnswer((_) async {});
    when(() => mockPlugin.cancelAll()).thenAnswer((_) async {});
    when(() => mockPlugin.zonedSchedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: any(named: 'androidScheduleMode'),
          matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
          payload: any(named: 'payload'),
        )).thenAnswer((_) async {});

    when(() => mockApiClient.userId).thenReturn('user-1');
    when(() => mockApiClient.accessToken).thenReturn('token-abc');

    service = NotificationService(
      plugin: mockPlugin,
      preferences: preferences,
      apiClient: mockApiClient,
    );
  });

  tearDown(() async {
    service.dispose();
    await box.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('NotificationPreferences', () {
    test('defaults to disabled and 09:00 AM', () {
      expect(preferences.isEnabled('user-1'), isFalse);
      expect(
        preferences.getReminderTime('user-1'),
        const TimeOfDay(hour: 9, minute: 0),
      );
    });

    test('isolates preferences per user account', () async {
      await preferences.setEnabled('user-1', true);
      await preferences.setReminderTime(
        'user-1',
        const TimeOfDay(hour: 19, minute: 30),
      );

      expect(preferences.isEnabled('user-1'), isTrue);
      expect(
        preferences.getReminderTime('user-1'),
        const TimeOfDay(hour: 19, minute: 30),
      );

      // user-2 remains unaffected
      expect(preferences.isEnabled('user-2'), isFalse);
      expect(
        preferences.getReminderTime('user-2'),
        const TimeOfDay(hour: 9, minute: 0),
      );
    });
  });

  group('NotificationService - smart suppression & scheduling', () {
    test('schedules today when time is in the future and skipToday is false', () {
      final now = tz.TZDateTime(tz.local, 2026, 12, 8, 8, 0);
      final next = service.nextScheduledDate(
        const TimeOfDay(hour: 9, minute: 0),
        skipToday: false,
        nowOverride: now,
      );

      expect(next.year, 2026);
      expect(next.month, 12);
      expect(next.day, 8);
      expect(next.hour, 9);
      expect(next.minute, 0);
    });

    test('schedules tomorrow when time already passed today', () {
      final now = tz.TZDateTime(tz.local, 2026, 12, 8, 10, 0);
      final next = service.nextScheduledDate(
        const TimeOfDay(hour: 9, minute: 0),
        skipToday: false,
        nowOverride: now,
      );

      expect(next.day, 9);
      expect(next.hour, 9);
      expect(next.minute, 0);
    });

    test('skips today and schedules tomorrow when skipToday is true', () {
      final now = tz.TZDateTime(tz.local, 2026, 12, 8, 8, 0);
      final next = service.nextScheduledDate(
        const TimeOfDay(hour: 9, minute: 0),
        skipToday: true,
        nowOverride: now,
      );

      expect(next.day, 9);
      expect(next.hour, 9);
      expect(next.minute, 0);
    });

    test('syncDailyReminder cancels and does not schedule when disabled',
        () async {
      await preferences.setEnabled('user-1', false);

      await service.syncDailyReminder(
        userId: 'user-1',
        completedToday: false,
      );

      verify(() => mockPlugin.cancel(
          id: NotificationService.dailyCheckinNotificationId)).called(1);
      verifyNever(() => mockPlugin.zonedSchedule(
            id: any(named: 'id'),
            title: any(named: 'title'),
            body: any(named: 'body'),
            scheduledDate: any(named: 'scheduledDate'),
            notificationDetails: any(named: 'notificationDetails'),
            androidScheduleMode: any(named: 'androidScheduleMode'),
            matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
            payload: any(named: 'payload'),
          ));
    });

    test('cancelAll cancels all notifications on logout', () async {
      await service.cancelAll();
      verify(() => mockPlugin.cancelAll()).called(1);
    });
  });
}
