import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/gifting/data/datasources/gifting_remote_data_source.dart';
import 'package:thae_nge_lay/features/gifting/domain/models/gift_package.dart';
import 'package:thae_nge_lay/features/gifting/domain/models/gift_transaction.dart';
import 'package:thae_nge_lay/features/gifting/domain/repositories/gifting_repository.dart';

part 'gifting_repository_impl.g.dart';

class GiftingRepositoryImpl
    with ExceptionHandlerMixin
    implements GiftingRepository {
  final GiftingRemoteDataSource _remoteDataSource;

  GiftingRepositoryImpl({required GiftingRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, List<GiftPackage>>> getAvailableGiftPackages() {
    return handleEither(
      () => _remoteDataSource.getAvailableGiftPackages(),
      failureFactory: Failure.server,
      context: 'GiftingRepo.getAvailableGiftPackages',
    );
  }

  @override
  Future<Either<Failure, GiftTransaction>> initiateAndVerifyPayment({
    required String senderId,
    required String receiverId,
    required String coupleSpaceId,
    required String packageTitle,
    required int amountMmK,
    required PaymentProvider provider,
    required String note,
    String? transactionRef,
  }) async {
    if (amountMmK <= 0) {
      return const Left(
        Failure.payment('Gift amount must be greater than 0 MMK.'),
      );
    }
    return handleEither(
      () => _remoteDataSource.initiateAndVerifyPayment(
        senderId: senderId,
        receiverId: receiverId,
        coupleSpaceId: coupleSpaceId,
        packageTitle: packageTitle,
        amountMmK: amountMmK,
        provider: provider,
        note: note,
        transactionRef: transactionRef,
      ),
      failureFactory: Failure.payment,
      context: 'GiftingRepo.initiateAndVerifyPayment',
      fallbackMessage: 'Failed to process gift payment. Please try again.',
    );
  }

  @override
  Future<Either<Failure, int>> getUnseenGiftsCount({
    required String coupleSpaceId,
    required String receiverId,
  }) {
    return handleEither(
      () => _remoteDataSource.getUnseenGiftsCount(
        coupleSpaceId: coupleSpaceId,
        receiverId: receiverId,
      ),
      failureFactory: Failure.server,
      context: 'GiftingRepo.getUnseenGiftsCount',
    );
  }

  @override
  Future<Either<Failure, void>> markGiftsAsSeen({
    required String coupleSpaceId,
    required String receiverId,
  }) {
    return handleEither(
      () => _remoteDataSource.markGiftsAsSeen(
        coupleSpaceId: coupleSpaceId,
        receiverId: receiverId,
      ),
      failureFactory: Failure.server,
      context: 'GiftingRepo.markGiftsAsSeen',
    );
  }
}

@Riverpod(keepAlive: true)
GiftingRepository giftingRepository(Ref ref) {
  return GiftingRepositoryImpl(
    remoteDataSource: GiftingRemoteDataSourceImpl(
      dio: ref.watch(dioClientProvider),
    ),
  );
}
