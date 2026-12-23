import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/pairing/data/datasources/pairing_remote_data_source.dart';
import 'package:thae_nge_lay/features/pairing/domain/models/couple_space.dart';
import 'package:thae_nge_lay/features/pairing/domain/models/couple_summary.dart';
import 'package:thae_nge_lay/features/pairing/domain/repositories/pairing_repository.dart';

part 'pairing_repository_impl.g.dart';

class PairingRepositoryImpl
    with ExceptionHandlerMixin
    implements PairingRepository {
  final PairingRemoteDataSource _remoteDataSource;

  PairingRepositoryImpl({required PairingRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, String>> getOrCreateInviteCode(String userId) {
    return handleEither(
      () => _remoteDataSource.getOrCreateInviteCode(userId),
      failureFactory: Failure.server,
      context: 'PairingRepo.getOrCreateInviteCode',
    );
  }

  @override
  Future<Either<Failure, String>> generateNewInviteCode(String userId) {
    return handleEither(
      () => _remoteDataSource.generateNewInviteCode(userId),
      failureFactory: Failure.server,
      context: 'PairingRepo.generateNewInviteCode',
    );
  }

  @override
  Future<Either<Failure, CoupleSpace>> pairWithCode({
    required String currentUserId,
    required String inviteCode,
  }) async {
    if (inviteCode.trim().length != 6) {
      return const Left(
        Failure.pairing('Invite code must be exactly 6 characters.'),
      );
    }
    return handleEither(
      () => _remoteDataSource.pairWithCode(
        currentUserId: currentUserId,
        inviteCode: inviteCode,
      ),
      failureFactory: Failure.pairing,
      context: 'PairingRepo.pairWithCode',
    );
  }

  @override
  Future<Either<Failure, CoupleSpace?>> getCoupleSpace(String coupleSpaceId) {
    return handleEither(
      () => _remoteDataSource.getCoupleSpace(coupleSpaceId),
      failureFactory: Failure.server,
      context: 'PairingRepo.getCoupleSpace',
    );
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> checkPairingStatus(
    String userId,
  ) {
    return handleEither(
      () => _remoteDataSource.checkPairingStatus(userId),
      failureFactory: Failure.server,
      context: 'PairingRepo.checkPairingStatus',
    );
  }

  @override
  Future<Either<Failure, CoupleSummary>> getCoupleSummary({
    required String coupleSpaceId,
    String? userId,
  }) {
    return handleEither(
      () => _remoteDataSource.getCoupleSummary(
        coupleSpaceId: coupleSpaceId,
        userId: userId,
      ),
      failureFactory: Failure.server,
      context: 'PairingRepo.getCoupleSummary',
    );
  }

  @override
  Future<Either<Failure, CoupleSummary>> updateAnniversaryDate({
    required String coupleSpaceId,
    required DateTime anniversaryDate,
  }) {
    return handleEither(
      () => _remoteDataSource.updateAnniversaryDate(
        coupleSpaceId: coupleSpaceId,
        anniversaryDate: anniversaryDate,
      ),
      failureFactory: Failure.server,
      context: 'PairingRepo.updateAnniversaryDate',
    );
  }

  @override
  Future<Either<Failure, void>> unpair(String coupleSpaceId) {
    return handleEither(
      () => _remoteDataSource.unpair(coupleSpaceId),
      failureFactory: Failure.server,
      context: 'PairingRepo.unpair',
    );
  }
}

@Riverpod(keepAlive: true)
PairingRepository pairingRepository(Ref ref) {
  return PairingRepositoryImpl(
    remoteDataSource: PairingRemoteDataSourceImpl(
      dio: ref.watch(dioClientProvider),
    ),
  );
}
