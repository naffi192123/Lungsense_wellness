import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lungsense_wellness/core/network/api_client.dart';
import 'package:lungsense_wellness/core/notifications/notification_preferences.dart';
import 'package:lungsense_wellness/core/notifications/notification_service.dart';
import 'package:lungsense_wellness/features/auth/domain/entities/user_entity.dart';
import 'package:lungsense_wellness/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lungsense_wellness/features/auth/presentation/bloc/auth_state.dart';
import 'package:lungsense_wellness/features/profile/presentation/pages/profile_page.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

class MockApiClient extends Mock implements ApiClient {}

class MockNotificationService extends Mock implements NotificationService {}

class FakeNotificationPreferences extends NotificationPreferences {
  final Map<String, bool> _enabled = {};
  final Map<String, TimeOfDay> _times = {};

  FakeNotificationPreferences() : super(_DummyBox());

  @override
  bool isEnabled(String? userId) => _enabled[userId ?? 'default'] ?? false;

  @override
  Future<void> setEnabled(String? userId, bool enabled) async {
    _enabled[userId ?? 'default'] = enabled;
  }

  @override
  TimeOfDay getReminderTime(String? userId) =>
      _times[userId ?? 'default'] ??
      const TimeOfDay(
        hour: NotificationPreferences.defaultHour,
        minute: NotificationPreferences.defaultMinute,
      );

  @override
  Future<void> setReminderTime(String? userId, TimeOfDay time) async {
    _times[userId ?? 'default'] = time;
  }
}

class _DummyBox extends Mock implements Box {}

void main() {
  late FakeNotificationPreferences preferences;
  late MockAuthBloc mockAuthBloc;
  late MockApiClient mockApiClient;
  late MockNotificationService mockNotificationService;

  setUpAll(() {
    registerFallbackValue(const TimeOfDay(hour: 9, minute: 0));
  });

  setUp(() async {
    preferences = FakeNotificationPreferences();
    mockAuthBloc = MockAuthBloc();
    mockApiClient = MockApiClient();
    mockNotificationService = MockNotificationService();

    const user = UserEntity(id: 'u-1', email: 'naffi@example.com', name: 'Naffi');
    when(() => mockAuthBloc.state).thenReturn(const AuthAuthenticated(user));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockAuthBloc.close()).thenAnswer((_) async {});

    when(() => mockApiClient.userId).thenReturn('u-1');
    when(() => mockApiClient.userName).thenReturn('Naffi');
    when(() => mockApiClient.userEmail).thenReturn('naffi@example.com');

    when(() => mockNotificationService.scheduleDailyReminder(
          time: any(named: 'time'),
          skipToday: any(named: 'skipToday'),
        )).thenAnswer((_) async {});
    when(() => mockNotificationService.cancelDailyReminder())
        .thenAnswer((_) async {});
    when(() => mockNotificationService.openNotificationSettings())
        .thenAnswer((_) async => true);

    final sl = GetIt.instance;
    await sl.reset();
    sl.registerSingleton<ApiClient>(mockApiClient);
    sl.registerSingleton<NotificationPreferences>(preferences);
    sl.registerSingleton<NotificationService>(mockNotificationService);
  });

  tearDown(() async {
    await GetIt.instance.reset();
  });

  Widget createWidgetUnderTest() {
    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: const MaterialApp(
        home: ProfilePage(),
      ),
    );
  }

  testWidgets('displays Notifications section with OFF toggle by default',
      (tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump();

    expect(find.text('NOTIFICATIONS'), findsOneWidget);
    expect(find.text('Daily Check-in Reminder'), findsOneWidget);
    expect(find.text('Reminder Time'), findsNothing);

    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isFalse);
  });

  testWidgets('toggling ON with permission granted schedules reminder & shows time',
      (tester) async {
    when(() => mockNotificationService.requestPermission())
        .thenAnswer((_) async => true);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump();

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(preferences.isEnabled('u-1'), isTrue);
    expect(find.text('Reminder Time'), findsOneWidget);
    expect(find.text('9:00 AM'), findsOneWidget);
    verify(() => mockNotificationService.scheduleDailyReminder(
          time: const TimeOfDay(hour: 9, minute: 0),
          skipToday: false,
        )).called(1);

    // Toggle back OFF
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(preferences.isEnabled('u-1'), isFalse);
    expect(find.text('Reminder Time'), findsNothing);
    verify(() => mockNotificationService.cancelDailyReminder()).called(1);
  });

  testWidgets('toggling ON when permission denied keeps switch OFF & shows Open Settings',
      (tester) async {
    when(() => mockNotificationService.requestPermission())
        .thenAnswer((_) async => false);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump();

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(preferences.isEnabled('u-1'), isFalse);
    final switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isFalse);
    expect(find.text('Open Settings'), findsOneWidget);
  });
}
