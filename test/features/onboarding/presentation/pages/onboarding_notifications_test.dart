import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lungsense_wellness/core/network/api_client.dart';
import 'package:lungsense_wellness/core/notifications/notification_preferences.dart';
import 'package:lungsense_wellness/core/notifications/notification_service.dart';
import 'package:lungsense_wellness/features/diagnosis/data/datasources/diagnosis_remote_data_source.dart';
import 'package:lungsense_wellness/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:lungsense_wellness/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:lungsense_wellness/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:lungsense_wellness/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:mocktail/mocktail.dart';

class MockOnboardingBloc extends Mock implements OnboardingBloc {}

class MockDiagnosisRemoteDataSource extends Mock
    implements DiagnosisRemoteDataSource {}

class MockApiClient extends Mock implements ApiClient {}

class MockNotificationService extends Mock implements NotificationService {}

class _DummyBox extends Mock implements Box {}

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

void main() {
  late MockOnboardingBloc mockOnboardingBloc;
  late MockDiagnosisRemoteDataSource mockDiagnosisDataSource;
  late MockApiClient mockApiClient;
  late FakeNotificationPreferences preferences;
  late MockNotificationService mockNotificationService;
  late StreamController<OnboardingState> stateController;

  setUpAll(() {
    registerFallbackValue(const TimeOfDay(hour: 9, minute: 0));
    registerFallbackValue(const OnboardingLoadConditionsEvent());
  });

  setUp(() async {
    mockOnboardingBloc = MockOnboardingBloc();
    mockDiagnosisDataSource = MockDiagnosisRemoteDataSource();
    mockApiClient = MockApiClient();
    preferences = FakeNotificationPreferences();
    mockNotificationService = MockNotificationService();
    stateController = StreamController<OnboardingState>.broadcast();

    when(() => mockOnboardingBloc.state).thenReturn(
      OnboardingState.initial().copyWith(currentStep: 3),
    );
    when(() => mockOnboardingBloc.stream)
        .thenAnswer((_) => stateController.stream);
    when(() => mockOnboardingBloc.close()).thenAnswer((_) async {});
    when(() => mockOnboardingBloc.add(any())).thenReturn(null);

    when(() => mockDiagnosisDataSource.getDiagnosisOptions())
        .thenAnswer((_) async => ['No diagnosis', 'Asthma']);
    when(() => mockDiagnosisDataSource.getLatestDiagnosis())
        .thenAnswer((_) async => null);

    when(() => mockApiClient.userId).thenReturn('new-user-1');

    when(() => mockNotificationService.scheduleDailyReminder(
          time: any(named: 'time'),
          skipToday: any(named: 'skipToday'),
        )).thenAnswer((_) async {});
    when(() => mockNotificationService.cancelDailyReminder())
        .thenAnswer((_) async {});

    final sl = GetIt.instance;
    await sl.reset();
    sl.registerSingleton<OnboardingBloc>(mockOnboardingBloc);
    sl.registerSingleton<DiagnosisRemoteDataSource>(mockDiagnosisDataSource);
    sl.registerSingleton<ApiClient>(mockApiClient);
    sl.registerSingleton<NotificationPreferences>(preferences);
    sl.registerSingleton<NotificationService>(mockNotificationService);
  });

  tearDown(() async {
    stateController.close();
    await GetIt.instance.reset();
  });

  testWidgets('Onboarding Step 3 allows toggling daily reminders ON and OFF',
      (tester) async {
    when(() => mockNotificationService.requestPermission())
        .thenAnswer((_) async => true);

    await tester.pumpWidget(
      const MaterialApp(home: OnboardingPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily Check-in Reminders'), findsOneWidget);
    expect(find.text('Daily Check-in Reminder'), findsOneWidget);
    expect(find.text('Reminder Time'), findsNothing);

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(preferences.isEnabled('new-user-1'), isTrue);
    expect(find.text('Reminder Time'), findsOneWidget);
    expect(find.text('9:00 AM'), findsOneWidget);
    verify(() => mockNotificationService.scheduleDailyReminder(
          time: const TimeOfDay(hour: 9, minute: 0),
          skipToday: false,
        )).called(1);
  });
}
