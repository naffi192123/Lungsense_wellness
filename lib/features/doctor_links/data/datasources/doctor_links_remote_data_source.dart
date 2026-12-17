import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/doctor_link_entities.dart';

/// Contract for `/doctor-links` backend API operations.
abstract class DoctorLinksRemoteDataSource {
  Future<DoctorRequestEntity> sendConnectionRequest({
    required String doctorEmail,
    String? message,
  });

  Future<List<DoctorRequestEntity>> getRequests({String? box, String? status});

  Future<PendingLinkCountsEntity> getPendingCounts();

  Future<DoctorConnectionEntity?> acceptRequest(String requestId);

  Future<void> declineRequest(String requestId);

  Future<void> cancelRequest(String requestId);

  Future<List<DoctorConnectionEntity>> getConnections({bool includeEnded = false});

  Future<void> stopSharing(String linkId);

  Future<List<DoctorSharingHistoryEventEntity>> getSharingHistory();
}

class DoctorLinksRemoteDataSourceImpl implements DoctorLinksRemoteDataSource {
  final ApiClient apiClient;

  DoctorLinksRemoteDataSourceImpl(this.apiClient);

  @override
  Future<DoctorRequestEntity> sendConnectionRequest({
    required String doctorEmail,
    String? message,
  }) async {
    final trimmedMessage = message?.trim();
    final body = <String, dynamic>{
      'doctor_email': doctorEmail.trim(),
      if (trimmedMessage != null && trimmedMessage.isNotEmpty)
        'message': trimmedMessage,
    };

    final response = await apiClient.post('/doctor-links/requests', body: body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = _decodeJsonMap(response.body);
      if (decoded != null) {
        final reqMap = decoded['request'] is Map
            ? Map<String, dynamic>.from(decoded['request'] as Map)
            : decoded;
        return DoctorRequestEntity.fromJson(reqMap);
      }
      return DoctorRequestEntity(
        id: '',
        direction: 'patient_to_doctor',
        incoming: false,
        status: DoctorRequestStatus.pending,
        statusRaw: 'pending',
        message: trimmedMessage,
        createdAt: DateTime.now(),
        doctorName: doctorEmail.trim(),
        doctorEmail: doctorEmail.trim(),
      );
    }

    throw _buildServerException(response);
  }

  @override
  Future<List<DoctorRequestEntity>> getRequests({
    String? box,
    String? status,
  }) async {
    final queryParams = <String, String>{};
    if (box != null && box.isNotEmpty) queryParams['box'] = box;
    if (status != null && status.isNotEmpty) queryParams['status'] = status;

    final query = queryParams.isEmpty
        ? ''
        : '?${Uri(queryParameters: queryParams).query}';

    final response = await apiClient.get('/doctor-links/requests$query');
    if (response.statusCode == 200) {
      final items = _decodeJsonList(
        response.body,
        candidateKeys: const ['requests', 'items', 'entries', 'results', 'data'],
      );
      return items.map(DoctorRequestEntity.fromJson).toList();
    }

    throw _buildServerException(response);
  }

  @override
  Future<PendingLinkCountsEntity> getPendingCounts() async {
    final response = await apiClient.get('/doctor-links/requests/pending-count');
    if (response.statusCode == 200) {
      final decoded = _decodeJsonMap(response.body);
      if (decoded != null) {
        return PendingLinkCountsEntity.fromJson(decoded);
      }
      return const PendingLinkCountsEntity();
    }

    throw _buildServerException(response);
  }

  @override
  Future<DoctorConnectionEntity?> acceptRequest(String requestId) async {
    final response =
        await apiClient.post('/doctor-links/requests/$requestId/accept');
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = _decodeJsonMap(response.body);
      if (decoded == null) return null;
      final linkMap = decoded['link'] is Map
          ? Map<String, dynamic>.from(decoded['link'] as Map)
          : (decoded['connection'] is Map
              ? Map<String, dynamic>.from(decoded['connection'] as Map)
              : decoded);
      if (linkMap.containsKey('id') || linkMap.containsKey('link_id')) {
        return DoctorConnectionEntity.fromJson(linkMap);
      }
      return null;
    }

    throw _buildServerException(response);
  }

  @override
  Future<void> declineRequest(String requestId) async {
    final response =
        await apiClient.post('/doctor-links/requests/$requestId/decline');
    if (response.statusCode == 200 ||
        response.statusCode == 201 ||
        response.statusCode == 204) {
      return;
    }
    throw _buildServerException(response);
  }

  @override
  Future<void> cancelRequest(String requestId) async {
    final response =
        await apiClient.delete('/doctor-links/requests/$requestId');
    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }
    throw _buildServerException(response);
  }

  @override
  Future<List<DoctorConnectionEntity>> getConnections({
    bool includeEnded = false,
  }) async {
    final response =
        await apiClient.get('/doctor-links?include_ended=$includeEnded');
    if (response.statusCode == 200) {
      final items = _decodeJsonList(
        response.body,
        candidateKeys: const [
          'links',
          'connections',
          'items',
          'entries',
          'results',
          'data',
        ],
      );
      return items.map(DoctorConnectionEntity.fromJson).toList();
    }

    throw _buildServerException(response);
  }

  @override
  Future<void> stopSharing(String linkId) async {
    final response = await apiClient.delete('/doctor-links/$linkId');
    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }
    throw _buildServerException(response);
  }

  @override
  Future<List<DoctorSharingHistoryEventEntity>> getSharingHistory() async {
    final response = await apiClient.get('/doctor-links/history');
    if (response.statusCode == 200) {
      final items = _decodeJsonList(
        response.body,
        candidateKeys: const [
          'events',
          'history',
          'entries',
          'items',
          'results',
          'data',
        ],
      );
      return items.map(DoctorSharingHistoryEventEntity.fromJson).toList();
    }

    throw _buildServerException(response);
  }

  Map<String, dynamic>? _decodeJsonMap(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty || trimmed.startsWith('<')) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  List<Map<String, dynamic>> _decodeJsonList(
    String body, {
    required List<String> candidateKeys,
  }) {
    final trimmed = body.trim();
    if (trimmed.isEmpty || trimmed.startsWith('<')) return [];
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (decoded is Map) {
        for (final key in candidateKeys) {
          final value = decoded[key];
          if (value is List) {
            return value
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
      }
    } catch (_) {}
    return [];
  }

  ServerException _buildServerException(http.Response response) {
    String? errorCode;
    String? rawDetailMessage;

    final body = response.body.trim();
    if (body.isNotEmpty && !body.startsWith('<')) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          if (decoded['code'] != null) {
            errorCode = decoded['code'].toString().trim().toLowerCase();
          } else if (decoded['error'] is String) {
            errorCode = (decoded['error'] as String).trim().toLowerCase();
          }

          final detail = decoded['detail'];
          if (detail is Map) {
            errorCode ??=
                (detail['code'] ?? detail['error'])?.toString().trim().toLowerCase();
            rawDetailMessage =
                (detail['message'] ?? detail['msg'] ?? detail['detail'])
                    ?.toString();
          } else if (detail is List && detail.isNotEmpty) {
            final messages = <String>[];
            for (final item in detail) {
              if (item is Map && item['msg'] != null) {
                messages.add(item['msg'].toString());
              } else if (item != null) {
                messages.add(item.toString());
              }
            }
            if (messages.isNotEmpty) {
              rawDetailMessage = messages.join(' ');
            }
          } else if (detail is String && detail.trim().isNotEmpty) {
            rawDetailMessage = detail.trim();
            // Some backends send error code directly in plain-string `detail`.
            final normalized = detail.trim().toLowerCase();
            if (_knownErrorCodes.contains(normalized)) {
              errorCode ??= normalized;
            }
          }

          rawDetailMessage ??= decoded['message']?.toString();
        }
      } catch (_) {}
    }

    // Detect known error code embedded inside rawDetailMessage if not explicitly set.
    if (errorCode == null && rawDetailMessage != null) {
      final lower = rawDetailMessage.toLowerCase();
      for (final known in _knownErrorCodes) {
        if (lower.contains(known)) {
          errorCode = known;
          break;
        }
      }
    }

    final friendlyMessage = _mapFriendlyErrorMessage(
      statusCode: response.statusCode,
      errorCode: errorCode,
      rawMessage: rawDetailMessage,
    );

    return ServerException(
      friendlyMessage,
      code: errorCode ?? response.statusCode.toString(),
    );
  }

  static const Set<String> _knownErrorCodes = {
    'doctor_not_found',
    'already_linked',
    'conflict',
    'request_expired',
    'request_accepted',
    'request_declined',
    'request_cancelled',
  };

  String _mapFriendlyErrorMessage({
    required int statusCode,
    String? errorCode,
    String? rawMessage,
  }) {
    switch (errorCode) {
      case 'doctor_not_found':
        return 'No approved LungSense Pro doctor was found for that email address. The email must belong to an approved LungSense Pro doctor.';
      case 'already_linked':
        return 'You are already connected with this doctor.';
      case 'conflict':
        return 'This request conflicts with an existing connection or pending request.';
      case 'request_expired':
        return 'This connection request has expired. Pending requests expire after 14 days.';
      case 'request_accepted':
        return 'This connection request has already been accepted.';
      case 'request_declined':
        return 'This connection request has already been declined.';
      case 'request_cancelled':
        return 'This connection request has already been cancelled.';
    }

    if (statusCode == 401) {
      return 'Your session has expired. Please log in again.';
    }
    if (statusCode == 403) {
      return 'You do not have permission to perform this action.';
    }
    if (statusCode == 404) {
      if (rawMessage != null && rawMessage.toLowerCase().contains('doctor')) {
        return 'No approved LungSense Pro doctor was found for that email address. The email must belong to an approved LungSense Pro doctor.';
      }
      return rawMessage?.isNotEmpty == true
          ? rawMessage!
          : 'The requested doctor or connection could not be found.';
    }
    if (statusCode == 409) {
      return rawMessage?.isNotEmpty == true
          ? rawMessage!
          : 'This connection or request has already been updated.';
    }
    if (statusCode == 422) {
      return rawMessage?.isNotEmpty == true
          ? rawMessage!
          : 'Please check your input and try again.';
    }

    return rawMessage?.isNotEmpty == true
        ? rawMessage!
        : 'Something went wrong while communicating with the server ($statusCode).';
  }
}
