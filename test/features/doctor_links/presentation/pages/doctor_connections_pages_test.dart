import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lungsense_wellness/features/doctor_links/domain/entities/doctor_link_entities.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/bloc/doctor_links_bloc.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/bloc/doctor_links_event.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/bloc/doctor_links_state.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/pages/doctor_connections_page.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/pages/doctor_request_consent_page.dart';
import 'package:mocktail/mocktail.dart';

class MockDoctorLinksBloc extends Mock implements DoctorLinksBloc {}

void main() {
  late MockDoctorLinksBloc mockBloc;
  late StreamController<DoctorLinksState> stateController;

  setUpAll(() {
    registerFallbackValue(const DoctorLinksLoadOverviewEvent());
  });

  setUp(() {
    mockBloc = MockDoctorLinksBloc();
    stateController = StreamController<DoctorLinksState>.broadcast();
    when(() => mockBloc.close()).thenAnswer((_) async {});
  });

  tearDown(() {
    stateController.close();
  });

  testWidgets('DoctorConnectionsPage renders active doctor and pending badge',
      (tester) async {
    final state = DoctorLinksState(
      activeConnections: [
        DoctorConnectionEntity(
          id: 'link-1',
          doctorName: 'Dr. Ayesha Khan',
          doctorSpecialty: 'Pulmonology',
          doctorInstitution: 'City Respiratory Center',
          status: 'active',
          connectedAt: DateTime(2026, 12, 1, 10, 30),
        ),
      ],
      pendingCounts: const PendingLinkCountsEntity(incoming: 2, outgoing: 1),
    );

    when(() => mockBloc.state).thenReturn(state);
    when(() => mockBloc.stream).thenAnswer((_) => stateController.stream);

    await tester.pumpWidget(
      BlocProvider<DoctorLinksBloc>.value(
        value: mockBloc,
        child: const MaterialApp(home: DoctorConnectionsPage()),
      ),
    );
    await tester.pump();

    expect(find.text('Doctor Connections'), findsOneWidget);
    expect(find.text('Dr. Ayesha Khan'), findsOneWidget);
    expect(find.text('Pulmonology'), findsOneWidget);
    expect(find.text('City Respiratory Center'), findsOneWidget);
    expect(find.text('Connect with a doctor'), findsOneWidget);
    expect(find.text('Sharing history'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
  });

  testWidgets(
      'DoctorRequestConsentPage shows informed consent categories and actions',
      (tester) async {
    when(() => mockBloc.state).thenReturn(DoctorLinksState.initial());
    when(() => mockBloc.stream).thenAnswer((_) => stateController.stream);

    final request = DoctorRequestEntity(
      id: 'req-1',
      direction: 'doctor_to_patient',
      incoming: true,
      status: DoctorRequestStatus.pending,
      statusRaw: 'pending',
      doctorName: 'Dr. Omar Farooq',
      doctorSpecialty: 'Respiratory Medicine',
      doctorInstitution: 'National Lung Institute',
      createdAt: DateTime(2026, 12, 15, 9, 0),
      expiresAt: DateTime(2026, 12, 29, 9, 0),
    );

    await tester.pumpWidget(
      BlocProvider<DoctorLinksBloc>.value(
        value: mockBloc,
        child: MaterialApp(
          home: DoctorRequestConsentPage(request: request),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Dr. Omar Farooq'), findsOneWidget);
    expect(find.text('Personal health profile'), findsOneWidget);
    expect(find.text('Respiratory symptom check-ins'), findsOneWidget);
    expect(find.text('Cough recordings'), findsOneWidget);
    expect(find.text('Breathing recordings'), findsOneWidget);
    expect(find.text('Wellness scores and their available components'),
        findsOneWidget);
    expect(find.text('Reported diagnoses'), findsOneWidget);
    expect(find.text('Associated historical information'), findsOneWidget);
    expect(
      find.textContaining('By accepting this request, you allow this doctor'),
      findsOneWidget,
    );
    expect(find.text('Accept and share records'), findsOneWidget);
    expect(find.text('Decline request'), findsOneWidget);
    // Ensure no preselected checkboxes exist
    expect(find.byType(Checkbox), findsNothing);
  });
}
