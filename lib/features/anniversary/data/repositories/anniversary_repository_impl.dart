import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/anniversary/data/datasources/anniversary_remote_data_source.dart';
import 'package:thae_nge_lay/features/anniversary/domain/models/anniversary_milestone.dart';
import 'package:thae_nge_lay/features/anniversary/domain/repositories/anniversary_repository.dart';

part 'anniversary_repository_impl.g.dart';

class AnniversaryRepositoryImpl
    with ExceptionHandlerMixin
    implements AnniversaryRepository {
  final AnniversaryRemoteDataSource _remoteDataSource;

  AnniversaryRepositoryImpl({
    required AnniversaryRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, List<AnniversaryMilestone>>> getMilestones(
    String coupleSpaceId,
  ) {
    return handleEither(
      () => _remoteDataSource.getMilestones(coupleSpaceId),
      failureFactory: Failure.server,
      context: 'AnniversaryRepo.getMilestones',
    );
  }

  @override
  Future<Either<Failure, AnniversaryMilestone>> addMilestone({
    required String coupleSpaceId,
    required String title,
    required DateTime targetDate,
    required bool isRecurringAnnual,
    required String iconEmoji,
    String? note,
  }) async {
    if (title.trim().isEmpty) {
      return const Left(Failure.unexpected('Please enter a milestone title.'));
    }
    return handleEither(
      () => _remoteDataSource.addMilestone(
        coupleSpaceId: coupleSpaceId,
        title: title,
        targetDate: targetDate,
        isRecurringAnnual: isRecurringAnnual,
        iconEmoji: iconEmoji,
        note: note,
      ),
      failureFactory: Failure.server,
      context: 'AnniversaryRepo.addMilestone',
    );
  }

  @override
  Future<Either<Failure, void>> deleteMilestone(String milestoneId) {
    return handleEither(
      () => _remoteDataSource.deleteMilestone(milestoneId),
      failureFactory: Failure.server,
      context: 'AnniversaryRepo.deleteMilestone',
    );
  }
}

@Riverpod(keepAlive: true)
AnniversaryRepository anniversaryRepository(Ref ref) {
  return AnniversaryRepositoryImpl(
    remoteDataSource: AnniversaryRemoteDataSourceImpl(
      dio: ref.watch(dioClientProvider),
    ),
  );
}
