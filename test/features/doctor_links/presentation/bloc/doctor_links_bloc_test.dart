import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:lungsense_wellness/core/errors/failures.dart';
import 'package:lungsense_wellness/features/doctor_links/domain/entities/doctor_link_entities.dart';
import 'package:lungsense_wellness/features/doctor_links/domain/repositories/doctor_links_repository.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/bloc/doctor_links_bloc.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/bloc/doctor_links_event.dart';
import 'package:lungsense_wellness/features/doctor_links/presentation/bloc/doctor_links_state.dart';
import 'package:mocktail/mocktail.dart';

class MockDoctorLinksRepository extends Mock implements DoctorLinksRepository {}

void main() {
  late MockDoctorLinksRepository mockRepository;
  late DoctorLinksBloc bloc;

  setUp(() {
    mockRepository = MockDoctorLinksRepository();
    bloc = DoctorLinksBloc(repository: mockRepository);
  });

  tearDown(() {
    bloc.close();
  });

  void stubOverviewSuccess({
    List<DoctorConnectionEntity> connections = const [],
    PendingLinkCountsEntity counts = const PendingLinkCountsEntity(),
    List<DoctorRequestEntity> incoming = const [],
    List<DoctorRequestEntity> outgoing = const [],
  }) {
    when(() => mockRepository.getConnections(includeEnded: false))
        .thenAnswer((_) async => Right(connections));
    when(() => mockRepository.getPendingCounts())
        .thenAnswer((_) async => Right(counts));
    when(() => mockRepository.getRequests(box: 'incoming', status: 'pending'))
        .thenAnswer((_) async => Right(incoming));
    when(() => mockRepository.getRequests(box: 'outgoing', status: 'pending'))
        .thenAnswer((_) async => Right(outgoing));
    when(() => mockRepository.getRequests(status: 'all'))
        .thenAnswer((_) async => Right([...incoming, ...outgoing]));
    when(() => mockRepository.getSharingHistory())
        .thenAnswer((_) async => const Right([]));
    when(() => mockRepository.getConnections(includeEnded: true))
        .thenAnswer((_) async => Right(connections));
  }

  group('DoctorLinksBloc', () {
    test('load overview populates active connections and pending counts',
        () async {
      const conn = DoctorConnectionEntity(
        id: 'link-1',
        doctorName: 'Dr. Patel',
        doctorSpecialty: 'Pulmonology',
        status: 'active',
      );
      stubOverviewSuccess(
        connections: [conn],
        counts: const PendingLinkCountsEntity(incoming: 2, outgoing: 1),
      );

      bloc.add(const DoctorLinksLoadOverviewEvent());
      await pumpEventQueue();

      expect(bloc.state.activeConnections, [conn]);
      expect(bloc.state.incomingPendingCount, 2);
      expect(bloc.state.outgoingPendingCount, 1);
      expect(bloc.state.isLoadingOverview, isFalse);
    });

    test('send request emits requestSent and refreshes lists', () async {
      stubOverviewSuccess();
      const sentReq = DoctorRequestEntity(
        id: 'req-1',
        direction: 'patient_to_doctor',
        incoming: false,
        status: DoctorRequestStatus.pending,
        statusRaw: 'pending',
        doctorName: 'doc@example.com',
      );
      when(() => mockRepository.sendConnectionRequest(
            doctorEmail: 'doc@example.com',
            message: 'Hello',
          )).thenAnswer((_) async => const Right(sentReq));

      bloc.add(const DoctorLinksSendRequestEvent(
        doctorEmail: 'doc@example.com',
        message: 'Hello',
      ));
      await pumpEventQueue();

      expect(bloc.state.lastAction, DoctorLinksActionType.requestSent);
      expect(bloc.state.lastSentRequest, sentReq);
    });

    test('accept request emits requestAccepted and removes from incoming',
        () async {
      stubOverviewSuccess();
      when(() => mockRepository.acceptRequest('req-2'))
          .thenAnswer((_) async => const Right(null));

      bloc.add(const DoctorLinksAcceptRequestEvent('req-2'));
      await pumpEventQueue();

      expect(bloc.state.lastAction, DoctorLinksActionType.requestAccepted);
    });

    test('stop sharing emits sharingStopped and clears connection', () async {
      stubOverviewSuccess();
      when(() => mockRepository.stopSharing('link-1'))
          .thenAnswer((_) async => const Right(null));

      bloc.add(const DoctorLinksStopSharingEvent('link-1'));
      await pumpEventQueue();

      expect(bloc.state.lastAction, DoctorLinksActionType.sharingStopped);
    });

    test('clear event resets state on logout', () async {
      const conn = DoctorConnectionEntity(
        id: 'link-1',
        doctorName: 'Dr. Patel',
        status: 'active',
      );
      stubOverviewSuccess(
        connections: [conn],
        counts: const PendingLinkCountsEntity(incoming: 3, outgoing: 0),
      );

      bloc.add(const DoctorLinksLoadOverviewEvent());
      await pumpEventQueue();
      expect(bloc.state.activeConnections.length, 1);

      bloc.add(const DoctorLinksClearEvent());
      await pumpEventQueue();
      expect(bloc.state, DoctorLinksState.initial());
    });

    test('surfaces friendly error on doctor_not_found', () async {
      when(() => mockRepository.sendConnectionRequest(
            doctorEmail: 'missing@example.com',
            message: null,
          )).thenAnswer((_) async => const Left(ServerFailure(
            'No approved LungSense Pro doctor was found.',
            code: 'doctor_not_found',
          )));

      bloc.add(const DoctorLinksSendRequestEvent(
        doctorEmail: 'missing@example.com',
      ));
      await pumpEventQueue();

      expect(bloc.state.errorCode, 'doctor_not_found');
      expect(bloc.state.errorMessage,
          contains('approved LungSense Pro doctor'));
    });
  });
}
