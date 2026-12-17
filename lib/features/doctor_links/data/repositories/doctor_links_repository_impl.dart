import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/doctor_link_entities.dart';
import '../../domain/repositories/doctor_links_repository.dart';
import '../datasources/doctor_links_remote_data_source.dart';

class DoctorLinksRepositoryImpl implements DoctorLinksRepository {
  final DoctorLinksRemoteDataSource remoteDataSource;

  DoctorLinksRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, DoctorRequestEntity>> sendConnectionRequest({
    required String doctorEmail,
    String? message,
  }) async {
    try {
      final result = await remoteDataSource.sendConnectionRequest(
        doctorEmail: doctorEmail,
        message: message,
      );
      return Right(result);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<DoctorRequestEntity>>> getRequests({
    String? box,
    String? status,
  }) async {
    try {
      final result = await remoteDataSource.getRequests(
        box: box,
        status: status,
      );
      return Right(result);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PendingLinkCountsEntity>> getPendingCounts() async {
    try {
      final result = await remoteDataSource.getPendingCounts();
      return Right(result);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, DoctorConnectionEntity?>> acceptRequest(
      String requestId) async {
    try {
      final result = await remoteDataSource.acceptRequest(requestId);
      return Right(result);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> declineRequest(String requestId) async {
    try {
      await remoteDataSource.declineRequest(requestId);
      return const Right(null);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> cancelRequest(String requestId) async {
    try {
      await remoteDataSource.cancelRequest(requestId);
      return const Right(null);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<DoctorConnectionEntity>>> getConnections({
    bool includeEnded = false,
  }) async {
    try {
      final result = await remoteDataSource.getConnections(
        includeEnded: includeEnded,
      );
      return Right(result);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> stopSharing(String linkId) async {
    try {
      await remoteDataSource.stopSharing(linkId);
      return const Right(null);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<DoctorSharingHistoryEventEntity>>>
      getSharingHistory() async {
    try {
      final result = await remoteDataSource.getSharingHistory();
      return Right(result);
    } on ConnectionException catch (e) {
      return Left(ConnectionFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
