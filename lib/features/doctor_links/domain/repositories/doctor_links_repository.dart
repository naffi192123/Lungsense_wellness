import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/doctor_link_entities.dart';

/// Repository contract for managing LungSense Wellness <-> LungSense Pro doctor connections.
abstract class DoctorLinksRepository {
  Future<Either<Failure, DoctorRequestEntity>> sendConnectionRequest({
    required String doctorEmail,
    String? message,
  });

  Future<Either<Failure, List<DoctorRequestEntity>>> getRequests({
    String? box,
    String? status,
  });

  Future<Either<Failure, PendingLinkCountsEntity>> getPendingCounts();

  Future<Either<Failure, DoctorConnectionEntity?>> acceptRequest(
      String requestId);

  Future<Either<Failure, void>> declineRequest(String requestId);

  Future<Either<Failure, void>> cancelRequest(String requestId);

  Future<Either<Failure, List<DoctorConnectionEntity>>> getConnections({
    bool includeEnded = false,
  });

  Future<Either<Failure, void>> stopSharing(String linkId);

  Future<Either<Failure, List<DoctorSharingHistoryEventEntity>>>
      getSharingHistory();
}
