import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lungsense_wellness/core/errors/exceptions.dart';
import 'package:lungsense_wellness/core/network/api_client.dart';
import 'package:lungsense_wellness/features/doctor_links/data/datasources/doctor_links_remote_data_source.dart';
import 'package:lungsense_wellness/features/doctor_links/domain/entities/doctor_link_entities.dart';
import 'package:mocktail/mocktail.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late MockApiClient mockApiClient;
  late DoctorLinksRemoteDataSourceImpl dataSource;

  setUp(() {
    mockApiClient = MockApiClient();
    dataSource = DoctorLinksRemoteDataSourceImpl(mockApiClient);
  });

  group('DoctorLinksRemoteDataSourceImpl - endpoints', () {
    test('sendConnectionRequest posts to /doctor-links/requests', () async {
      when(() => mockApiClient.post(
            '/doctor-links/requests',
            body: {
              'doctor_email': 'doctor@example.com',
              'message': 'Please review my records.',
            },
          )).thenAnswer((_) async => http.Response(
            jsonEncode({
              'id': 'req-1',
              'direction': 'patient_to_doctor',
              'incoming': false,
              'status': 'pending',
              'message': 'Please review my records.',
              'doctor_name': 'Dr. Smith',
            }),
            201,
          ));

      final res = await dataSource.sendConnectionRequest(
        doctorEmail: 'doctor@example.com',
        message: 'Please review my records.',
      );

      expect(res.id, 'req-1');
      expect(res.status, DoctorRequestStatus.pending);
      expect(res.incoming, isFalse);
    });

    test('getRequests passes box & status query params', () async {
      when(() => mockApiClient
              .get('/doctor-links/requests?box=incoming&status=pending'))
          .thenAnswer((_) async => http.Response(
                jsonEncode([
                  {
                    'id': 'req-2',
                    'direction': 'doctor_to_patient',
                    'incoming': true,
                    'status': 'pending',
                    'doctor_name': 'Dr. Patel',
                    'doctor_specialty': 'Pulmonology',
                    'doctor_institution': 'City Hospital',
                  }
                ]),
                200,
              ));

      final list =
          await dataSource.getRequests(box: 'incoming', status: 'pending');
      expect(list.length, 1);
      expect(list.first.doctorName, 'Dr. Patel');
      expect(list.first.incoming, isTrue);
    });

    test('getPendingCounts parses incoming and outgoing counts', () async {
      when(() => mockApiClient.get('/doctor-links/requests/pending-count'))
          .thenAnswer((_) async => http.Response(
                jsonEncode({'incoming': 2, 'outgoing': 1}),
                200,
              ));

      final counts = await dataSource.getPendingCounts();
      expect(counts.incoming, 2);
      expect(counts.outgoing, 1);
    });

    test('acceptRequest posts to /doctor-links/requests/{id}/accept',
        () async {
      when(() => mockApiClient.post('/doctor-links/requests/req-2/accept'))
          .thenAnswer((_) async => http.Response(
                jsonEncode({
                  'id': 'link-1',
                  'doctor_name': 'Dr. Patel',
                  'status': 'active',
                }),
                200,
              ));

      final conn = await dataSource.acceptRequest('req-2');
      expect(conn?.id, 'link-1');
      expect(conn?.isActive, isTrue);
    });

    test('declineRequest posts to /doctor-links/requests/{id}/decline',
        () async {
      when(() => mockApiClient.post('/doctor-links/requests/req-2/decline'))
          .thenAnswer((_) async => http.Response('', 204));

      await dataSource.declineRequest('req-2');
      verify(() => mockApiClient.post('/doctor-links/requests/req-2/decline'))
          .called(1);
    });

    test('cancelRequest calls DELETE /doctor-links/requests/{id}', () async {
      when(() => mockApiClient.delete('/doctor-links/requests/req-1'))
          .thenAnswer((_) async => http.Response('', 204));

      await dataSource.cancelRequest('req-1');
      verify(() => mockApiClient.delete('/doctor-links/requests/req-1'))
          .called(1);
    });

    test('getConnections passes include_ended query param', () async {
      when(() => mockApiClient.get('/doctor-links?include_ended=false'))
          .thenAnswer((_) async => http.Response(
                jsonEncode({
                  'links': [
                    {
                      'id': 'link-10',
                      'doctor_name': 'Dr. Adams',
                      'doctor_specialty': 'Pulmonology',
                      'doctor_institution': 'Metro Clinic',
                      'status': 'active',
                    }
                  ],
                }),
                200,
              ));

      final connections = await dataSource.getConnections(includeEnded: false);
      expect(connections.length, 1);
      expect(connections.first.id, 'link-10');
    });

    test('stopSharing calls DELETE /doctor-links/{link_id}', () async {
      when(() => mockApiClient.delete('/doctor-links/link-10'))
          .thenAnswer((_) async => http.Response('', 204));

      await dataSource.stopSharing('link-10');
      verify(() => mockApiClient.delete('/doctor-links/link-10')).called(1);
    });

    test('getSharingHistory calls GET /doctor-links/history', () async {
      when(() => mockApiClient.get('/doctor-links/history'))
          .thenAnswer((_) async => http.Response(
                jsonEncode([
                  {
                    'id': 'ev-1',
                    'event_type': 'connection_established',
                    'actor_side': 'patient',
                    'doctor_name': 'Dr. Adams',
                    'created_at': '2026-12-18T00:00:00Z',
                  }
                ]),
                200,
              ));

      final history = await dataSource.getSharingHistory();
      expect(history.length, 1);
      expect(history.first.eventType, 'connection_established');
      expect(history.first.actorSide, 'patient');
    });
  });

  group('DoctorLinksRemoteDataSourceImpl - error handling', () {
    test('maps doctor_not_found structured error', () async {
      when(() => mockApiClient.post('/doctor-links/requests',
              body: any(named: 'body')))
          .thenAnswer((_) async => http.Response(
                jsonEncode({
                  'detail': {'code': 'doctor_not_found', 'message': 'Not found'}
                }),
                404,
              ));

      expect(
        () => dataSource.sendConnectionRequest(doctorEmail: 'unknown@x.com'),
        throwsA(isA<ServerException>()
            .having((e) => e.code, 'code', 'doctor_not_found')
            .having((e) => e.message, 'message',
                contains('approved LungSense Pro doctor'))),
      );
    });

    test('maps already_linked & request_expired & FastAPI 422 list', () async {
      when(() => mockApiClient.post('/doctor-links/requests/r1/accept'))
          .thenAnswer((_) async => http.Response(
                jsonEncode({'detail': 'request_expired'}),
                409,
              ));

      expect(
        () => dataSource.acceptRequest('r1'),
        throwsA(isA<ServerException>()
            .having((e) => e.code, 'code', 'request_expired')),
      );

      when(() => mockApiClient.post('/doctor-links/requests',
              body: any(named: 'body')))
          .thenAnswer((_) async => http.Response(
                jsonEncode({
                  'detail': [
                    {'msg': 'value is not a valid email address'}
                  ]
                }),
                422,
              ));

      expect(
        () => dataSource.sendConnectionRequest(doctorEmail: 'bad'),
        throwsA(isA<ServerException>()
            .having((e) => e.message, 'message', contains('valid email'))),
      );
    });
  });
}
