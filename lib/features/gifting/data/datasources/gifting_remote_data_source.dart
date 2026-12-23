import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/gifting/domain/models/gift_package.dart';
import 'package:thae_nge_lay/features/gifting/domain/models/gift_transaction.dart';

abstract interface class GiftingRemoteDataSource {
  Future<List<GiftPackage>> getAvailableGiftPackages();
  Future<GiftTransaction> initiateAndVerifyPayment({
    required String senderId,
    required String receiverId,
    required String coupleSpaceId,
    required String packageTitle,
    required int amountMmK,
    required PaymentProvider provider,
    required String note,
    String? transactionRef,
  });
  Future<int> getUnseenGiftsCount({
    required String coupleSpaceId,
    required String receiverId,
  });
  Future<void> markGiftsAsSeen({
    required String coupleSpaceId,
    required String receiverId,
  });
}

class GiftingRemoteDataSourceImpl
    with ExceptionHandlerMixin
    implements GiftingRemoteDataSource {
  final Dio _dio;
  final Uuid _uuid = const Uuid();

  GiftingRemoteDataSourceImpl({required Dio dio}) : _dio = dio;

  final List<GiftPackage> _packages = const [
    GiftPackage(
      id: 'pkg_monetary_10k',
      title: 'Pocket Love Blessing',
      description: 'Sweet pocket money for snacks & coffee',
      amountMmK: 10000,
      iconEmoji: 'coffee',
      categoryTag: 'Monetary',
    ),
    GiftPackage(
      id: 'pkg_boba',
      title: 'Sweet Boba & Bakery Date',
      description: 'Treat your love to their favorite brown sugar boba',
      amountMmK: 15000,
      iconEmoji: 'local_drink',
      categoryTag: 'Virtual Treat',
    ),
    GiftPackage(
      id: 'pkg_monetary_30k',
      title: 'Darling Grocery Fund',
      description: 'Care package for their daily happiness',
      amountMmK: 30000,
      iconEmoji: 'cake',
      categoryTag: 'Monetary',
    ),
    GiftPackage(
      id: 'pkg_roses',
      title: '99 Red Roses Bouquet',
      description: 'Symbol of eternal devotion across the distance',
      amountMmK: 35000,
      iconEmoji: 'local_florist',
      categoryTag: 'Romantic Package',
    ),
    GiftPackage(
      id: 'pkg_monetary_50k',
      title: 'Monthly Couple Gift',
      description: 'Golden blessing for your beloved',
      amountMmK: 50000,
      iconEmoji: 'card_giftcard',
      categoryTag: 'Monetary',
    ),
    GiftPackage(
      id: 'pkg_dinner',
      title: 'Romantic Candlelight Dinner',
      description: 'Luxurious dinner blessing to celebrate your bond',
      amountMmK: 80000,
      iconEmoji: 'wine_bar',
      categoryTag: 'Romantic Package',
    ),
    GiftPackage(
      id: 'pkg_flight',
      title: 'LDR Reunion Flight Fund',
      description: 'Bringing you closer for the next flight visit',
      amountMmK: 150000,
      iconEmoji: 'flight',
      categoryTag: 'Reunion Fund',
    ),
  ];

  @override
  Future<List<GiftPackage>> getAvailableGiftPackages() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _packages;
  }

  @override
  Future<GiftTransaction> initiateAndVerifyPayment({
    required String senderId,
    required String receiverId,
    required String coupleSpaceId,
    required String packageTitle,
    required int amountMmK,
    required PaymentProvider provider,
    required String note,
    String? transactionRef,
  }) async {
    final prefix = provider == PaymentProvider.kbzPay ? 'KBZ' : 'WAVE';
    final fallbackRef = transactionRef ?? '$prefix-${DateTime.now().millisecondsSinceEpoch % 1000000}';
    final response = await _dio.post(
      ApiEndpoints.giftingPayPath,
      data: {
        'senderId': senderId,
        'receiverId': receiverId,
        'coupleSpaceId': coupleSpaceId,
        'packageTitle': packageTitle,
        'amountMmK': amountMmK,
        'provider': provider == PaymentProvider.kbzPay ? 'KBZPAY' : 'WAVEPAY',
        'note': note,
        'transactionRef': fallbackRef,
      },
    );
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data;
      return GiftTransaction(
        id: data['id']?.toString() ?? 'tx_${_uuid.v4().substring(0, 8)}',
        senderId: senderId,
        receiverId: receiverId,
        coupleSpaceId: coupleSpaceId,
        packageTitle: packageTitle,
        amountMmK: amountMmK,
        provider: provider,
        note: note.isNotEmpty ? note : 'Sending love across the miles',
        status: TransactionStatus.completed,
        transactionRef: data['transactionRef']?.toString() ?? fallbackRef,
        createdAt: DateTime.now(),
      );
    }
    throw const AppException(
      'Failed to process gift payment. Unexpected server response.',
    );
  }

  @override
  Future<int> getUnseenGiftsCount({
    required String coupleSpaceId,
    required String receiverId,
  }) async {
    try {
      final response = await _dio.get(
        '${ApiEndpoints.giftingUnseenPath}/$coupleSpaceId',
        queryParameters: {'receiverId': receiverId},
      );
      if (response.statusCode == 200 && response.data != null) {
        return (response.data['unseenCount'] as num?)?.toInt() ?? 0;
      }
    } catch (e, stackTrace) {
      logError(e, stackTrace, context: 'Gifting.getUnseenGiftsCount');
    }
    return 0;
  }

  @override
  Future<void> markGiftsAsSeen({
    required String coupleSpaceId,
    required String receiverId,
  }) async {
    try {
      await _dio.post(
        '${ApiEndpoints.giftingMarkSeenPath}/$coupleSpaceId',
        queryParameters: {'receiverId': receiverId},
      );
    } catch (e, stackTrace) {
      logError(e, stackTrace, context: 'Gifting.markGiftsAsSeen');
    }
  }
}
