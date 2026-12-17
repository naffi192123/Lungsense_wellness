import 'package:equatable/equatable.dart';

/// Status of a connection request between a Wellness user and a Pro doctor.
enum DoctorRequestStatus {
  pending,
  accepted,
  declined,
  cancelled,
  expired,
  unknown;

  static DoctorRequestStatus fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'pending':
        return DoctorRequestStatus.pending;
      case 'accepted':
        return DoctorRequestStatus.accepted;
      case 'declined':
        return DoctorRequestStatus.declined;
      case 'cancelled':
      case 'canceled':
        return DoctorRequestStatus.cancelled;
      case 'expired':
        return DoctorRequestStatus.expired;
      default:
        return DoctorRequestStatus.unknown;
    }
  }

  String get label {
    switch (this) {
      case DoctorRequestStatus.pending:
        return 'Pending';
      case DoctorRequestStatus.accepted:
        return 'Accepted';
      case DoctorRequestStatus.declined:
        return 'Declined';
      case DoctorRequestStatus.cancelled:
        return 'Cancelled';
      case DoctorRequestStatus.expired:
        return 'Expired';
      case DoctorRequestStatus.unknown:
        return 'Unknown';
    }
  }
}

/// Represents an active or ended doctor-patient data-sharing connection.
class DoctorConnectionEntity extends Equatable {
  /// The connection UUID (`link_id`), used for DELETE /doctor-links/{link_id}.
  final String id;
  final String doctorName;
  final String? doctorEmail;
  final String? doctorSpecialty;
  final String? doctorInstitution;
  final String status;
  final DateTime? connectedAt;
  final DateTime? endedAt;
  final String? endedBy;

  const DoctorConnectionEntity({
    required this.id,
    required this.doctorName,
    this.doctorEmail,
    this.doctorSpecialty,
    this.doctorInstitution,
    required this.status,
    this.connectedAt,
    this.endedAt,
    this.endedBy,
  });

  bool get isActive {
    final normalized = status.trim().toLowerCase();
    return normalized == 'active' || (endedAt == null && normalized != 'ended' && normalized != 'revoked');
  }

  factory DoctorConnectionEntity.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['link_id'];
    final rawConnected = json['connected_at'] ?? json['created_at'] ?? json['accepted_at'];
    final rawEnded = json['ended_at'] ?? json['revoked_at'];
    return DoctorConnectionEntity(
      id: rawId?.toString() ?? '',
      doctorName: (json['doctor_name'] as String?)?.trim().isNotEmpty == true
          ? (json['doctor_name'] as String).trim()
          : (json['doctor_email'] as String? ?? 'Doctor'),
      doctorEmail: json['doctor_email'] as String?,
      doctorSpecialty: json['doctor_specialty'] as String?,
      doctorInstitution: json['doctor_institution'] as String?,
      status: (json['status'] as String?) ?? 'active',
      connectedAt: rawConnected != null
          ? DateTime.tryParse(rawConnected.toString())?.toLocal()
          : null,
      endedAt: rawEnded != null
          ? DateTime.tryParse(rawEnded.toString())?.toLocal()
          : null,
      endedBy: (json['ended_by'] ?? json['revoked_by']) as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        doctorName,
        doctorEmail,
        doctorSpecialty,
        doctorInstitution,
        status,
        connectedAt,
        endedAt,
        endedBy,
      ];
}

/// Represents a doctor-patient connection request (incoming or outgoing).
class DoctorRequestEntity extends Equatable {
  final String id;
  final String direction;
  final bool incoming;
  final DoctorRequestStatus status;
  final String statusRaw;
  final String? message;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? respondedAt;
  final String doctorName;
  final String? doctorSpecialty;
  final String? doctorInstitution;
  final String? doctorEmail;

  const DoctorRequestEntity({
    required this.id,
    required this.direction,
    required this.incoming,
    required this.status,
    required this.statusRaw,
    this.message,
    this.createdAt,
    this.expiresAt,
    this.respondedAt,
    required this.doctorName,
    this.doctorSpecialty,
    this.doctorInstitution,
    this.doctorEmail,
  });

  bool get isPending => status == DoctorRequestStatus.pending;

  factory DoctorRequestEntity.fromJson(Map<String, dynamic> json) {
    final direction = (json['direction'] as String?) ?? '';
    final incoming = json['incoming'] as bool? ??
        (direction.toLowerCase() == 'doctor_to_patient');
    final rawStatus = (json['status'] as String?) ?? 'pending';
    final doctorName = (json['doctor_name'] as String?)?.trim().isNotEmpty == true
        ? (json['doctor_name'] as String).trim()
        : (json['doctor_email'] as String? ?? 'LungSense Pro Doctor');

    return DoctorRequestEntity(
      id: (json['id'] ?? json['request_id'])?.toString() ?? '',
      direction: direction,
      incoming: incoming,
      status: DoctorRequestStatus.fromString(rawStatus),
      statusRaw: rawStatus,
      message: json['message'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())?.toLocal()
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())?.toLocal()
          : null,
      respondedAt: json['responded_at'] != null
          ? DateTime.tryParse(json['responded_at'].toString())?.toLocal()
          : null,
      doctorName: doctorName,
      doctorSpecialty: json['doctor_specialty'] as String?,
      doctorInstitution: json['doctor_institution'] as String?,
      doctorEmail: json['doctor_email'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        direction,
        incoming,
        status,
        statusRaw,
        message,
        createdAt,
        expiresAt,
        respondedAt,
        doctorName,
        doctorSpecialty,
        doctorInstitution,
        doctorEmail,
      ];
}

/// Counts of pending incoming and outgoing connection requests.
class PendingLinkCountsEntity extends Equatable {
  final int incoming;
  final int outgoing;

  const PendingLinkCountsEntity({
    this.incoming = 0,
    this.outgoing = 0,
  });

  int get total => incoming + outgoing;

  factory PendingLinkCountsEntity.fromJson(Map<String, dynamic> json) {
    return PendingLinkCountsEntity(
      incoming: (json['incoming'] as num?)?.toInt() ?? 0,
      outgoing: (json['outgoing'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [incoming, outgoing];
}

/// Represents a chronological event in the sharing history timeline.
class DoctorSharingHistoryEventEntity extends Equatable {
  final String id;
  final String eventType;
  final String? actorSide;
  final String? actorName;
  final String? doctorName;
  final String? doctorInstitution;
  final String? doctorSpecialty;
  final String? message;
  final DateTime? createdAt;
  final Map<String, dynamic>? metadata;

  const DoctorSharingHistoryEventEntity({
    required this.id,
    required this.eventType,
    this.actorSide,
    this.actorName,
    this.doctorName,
    this.doctorInstitution,
    this.doctorSpecialty,
    this.message,
    this.createdAt,
    this.metadata,
  });

  factory DoctorSharingHistoryEventEntity.fromJson(Map<String, dynamic> json) {
    final rawCreated = json['created_at'] ?? json['timestamp'];
    return DoctorSharingHistoryEventEntity(
      id: (json['id'] ?? json['event_id'])?.toString() ?? '',
      eventType: (json['event_type'] ?? json['type'] ?? 'event').toString(),
      actorSide: (json['actor_side'] ?? json['actor']) as String?,
      actorName: json['actor_name'] as String?,
      doctorName: json['doctor_name'] as String?,
      doctorInstitution: json['doctor_institution'] as String?,
      doctorSpecialty: json['doctor_specialty'] as String?,
      message: json['message'] as String?,
      createdAt: rawCreated != null
          ? DateTime.tryParse(rawCreated.toString())?.toLocal()
          : null,
      metadata: json['metadata'] is Map
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        eventType,
        actorSide,
        actorName,
        doctorName,
        doctorInstitution,
        doctorSpecialty,
        message,
        createdAt,
        metadata,
      ];
}

/// Informational list of Wellness data categories shared when a connection is active.
/// The backend does not currently support selective category sharing.
abstract class SharedWellnessCategories {
  static const List<String> all = [
    'Personal health profile',
    'Respiratory symptom check-ins',
    'Cough recordings',
    'Breathing recordings',
    'Wellness scores and their available components',
    'Reported diagnoses',
    'Associated historical information',
  ];
}
