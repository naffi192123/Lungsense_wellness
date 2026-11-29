import 'package:flutter_test/flutter_test.dart';
import 'package:lungsense_wellness/features/history/data/datasources/history_remote_data_source.dart';
import 'package:lungsense_wellness/features/history/data/repositories/history_repository_impl.dart';

class MockHistoryRemoteDataSource implements HistoryRemoteDataSource {
  Map<String, dynamic> response = {'count': 0, 'entries': []};

  @override
  Future<Map<String, dynamic>> getHistory({int limit = 50, int offset = 0}) async {
    return response;
  }
}

void main() {
  late MockHistoryRemoteDataSource mockDataSource;
  late HistoryRepositoryImpl repository;

  setUp(() {
    mockDataSource = MockHistoryRemoteDataSource();
    repository = HistoryRepositoryImpl(remoteDataSource: mockDataSource);
  });

  group('HistoryRepositoryImpl - checkin_id grouping', () {
    test('groups multiple records with the same checkin_id into ONE single entry', () async {
      mockDataSource.response = {
        'count': 3,
        'entries': [
          {
            'type': 'cough',
            'checkin_id': 'chk-101',
            'timestamp': '2026-11-24T10:00:00Z',
            'status': 'complete',
            'results': {'quality_score': 85},
            'error': null,
          },
          {
            'type': 'breathing',
            'checkin_id': 'chk-101',
            'timestamp': '2026-11-24T10:02:00Z',
            'status': 'complete',
            'results': {'breathing_rate_bpm': 16.5},
            'error': null,
          },
          {
            'type': 'symptom',
            'checkin_id': 'chk-101',
            'timestamp': '2026-11-24T10:03:00Z',
            'status': 'complete',
            'results': {'breathlessness': 1},
            'error': null,
          },
          {
            'type': 'cough',
            'checkin_id': 'chk-102',
            'timestamp': '2026-11-23T08:00:00Z',
            'status': 'failed',
            'results': null,
            'error': 'Recording too short',
          },
        ],
      };

      final result = await repository.getHistory(limit: 50, offset: 0);

      // Should be grouped into 2 entries (chk-101 and chk-102)
      expect(result.length, 2);

      final chk101 = result.firstWhere((e) => e.checkinId == 'chk-101');
      expect(chk101.records.length, 3);
      expect(chk101.hasCough, isTrue);
      expect(chk101.hasBreathing, isTrue);
      expect(chk101.hasSymptom, isTrue);
      expect(chk101.overallStatus, 'complete');
      expect(chk101.title, 'Daily Check-in');

      // Latest timestamp should be 10:03:00
      expect(chk101.latestTimestamp, DateTime.parse('2026-11-24T10:03:00Z').toLocal());

      final chk102 = result.firstWhere((e) => e.checkinId == 'chk-102');
      expect(chk102.records.length, 1);
      expect(chk102.overallStatus, 'failed');
      expect(chk102.errorMessage, 'Recording too short');
    });

    test('sorts consolidated entries newest first', () async {
      mockDataSource.response = {
        'count': 2,
        'entries': [
          {
            'type': 'cough',
            'checkin_id': 'older-chk',
            'timestamp': '2026-11-20T10:00:00Z',
            'status': 'complete',
          },
          {
            'type': 'cough',
            'checkin_id': 'newer-chk',
            'timestamp': '2026-11-24T10:00:00Z',
            'status': 'complete',
          },
        ],
      };

      final result = await repository.getHistory(limit: 50, offset: 0);

      expect(result.first.checkinId, 'newer-chk');
      expect(result.last.checkinId, 'older-chk');
    });

    test('never creates duplicate entries for the same checkin_id', () async {
      mockDataSource.response = {
        'count': 4,
        'entries': [
          {'type': 'cough', 'checkin_id': 'chk-999', 'timestamp': '2026-11-24T09:00:00Z', 'status': 'complete'},
          {'type': 'cough', 'checkin_id': 'chk-999', 'timestamp': '2026-11-24T09:01:00Z', 'status': 'complete'},
          {'type': 'breathing', 'checkin_id': 'chk-999', 'timestamp': '2026-11-24T09:02:00Z', 'status': 'complete'},
          {'type': 'symptom', 'checkin_id': 'chk-999', 'timestamp': '2026-11-24T09:03:00Z', 'status': 'complete'},
        ],
      };

      final result = await repository.getHistory(limit: 50, offset: 0);

      // All 4 records share the same checkin_id — must yield exactly ONE entry
      expect(result.length, 1);
      expect(result.first.checkinId, 'chk-999');
      expect(result.first.records.length, 4);
    });

    test('handles empty response gracefully', () async {
      mockDataSource.response = {'count': 0, 'entries': []};

      final result = await repository.getHistory(limit: 50, offset: 0);

      expect(result, isEmpty);
      expect(repository.totalCount, 0);
    });
  });
}
