import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/anniversary/domain/models/anniversary_milestone.dart';

abstract interface class AnniversaryRemoteDataSource {
  Future<List<AnniversaryMilestone>> getMilestones(String coupleSpaceId);
  Future<AnniversaryMilestone> addMilestone({
    required String coupleSpaceId,
    required String title,
    required DateTime targetDate,
    required bool isRecurringAnnual,
    required String iconEmoji,
    String? note,
  });
  Future<void> deleteMilestone(String milestoneId);
}

class AnniversaryRemoteDataSourceImpl
    with ExceptionHandlerMixin
    implements AnniversaryRemoteDataSource {
  final Dio? _dio;
  final Uuid _uuid = const Uuid();

  static const int maxMilestonesPerSpace = 100;
  static final Map<String, List<AnniversaryMilestone>> _milestonesStore = {};

  static void clearAll() {
    _milestonesStore.clear();
  }

  AnniversaryRemoteDataSourceImpl({Dio? dio}) : _dio = dio;

  List<AnniversaryMilestone> _getList(String coupleSpaceId) {
    return _milestonesStore.putIfAbsent(coupleSpaceId, () => []);
  }

  @override
  Future<List<AnniversaryMilestone>> getMilestones(String coupleSpaceId) async {
    if (_dio != null) {
      try {
        final response = await _dio.get(
          ApiEndpoints.milestonesPath,
          queryParameters: {'coupleSpaceId': coupleSpaceId},
        );
        if (response.statusCode == 200 && response.data is List) {
          final list = (response.data as List).map((raw) {
            final json = raw as Map<String, dynamic>;
            return AnniversaryMilestone(
              id: json['id'] as String? ?? 'ms_${_uuid.v4().substring(0, 8)}',
              title: json['title'] as String? ?? '',
              targetDate: json['targetDate'] != null
                  ? DateTime.parse(json['targetDate'].toString())
                  : DateTime.now(),
              isRecurringAnnual: json['isRecurringAnnual'] as bool? ?? true,
              iconEmoji: json['iconEmoji'] as String? ?? 'favorite',
              note: json['note'] as String?,
              category: json['category'] as String? ?? 'Anniversary',
            );
          }).toList();

          final capped = list.length > maxMilestonesPerSpace
              ? list.take(maxMilestonesPerSpace).toList()
              : list;
          _milestonesStore[coupleSpaceId] = capped;
          return capped;
        }
      } catch (e, stackTrace) {
        // Fallback to local store on network or mock conditions
        logError(e, stackTrace, context: 'AnniversaryDS.getMilestones');
      }
    }

    await Future.delayed(const Duration(milliseconds: 100));
    final list = _getList(coupleSpaceId);
    return List<AnniversaryMilestone>.from(list);
  }

  @override
  Future<AnniversaryMilestone> addMilestone({
    required String coupleSpaceId,
    required String title,
    required DateTime targetDate,
    required bool isRecurringAnnual,
    required String iconEmoji,
    String? note,
  }) async {
    final milestone = AnniversaryMilestone(
      id: 'ms_${_uuid.v4().substring(0, 8)}',
      title: title,
      targetDate: targetDate,
      isRecurringAnnual: isRecurringAnnual,
      iconEmoji: iconEmoji,
      note: note,
    );

    if (_dio != null) {
      try {
        final payload = {
          'id': milestone.id,
          'coupleSpaceId': coupleSpaceId,
          'title': title,
          'targetDate': targetDate.toIso8601String(),
          'isRecurringAnnual': isRecurringAnnual,
          'iconEmoji': iconEmoji,
          'note': note,
        };
        final response = await _dio.post(
          ApiEndpoints.milestonesPath,
          data: payload,
          queryParameters: {'coupleSpaceId': coupleSpaceId},
        );
        if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
          final resJson = response.data as Map<String, dynamic>;
          final serverMilestone = AnniversaryMilestone(
            id: resJson['id'] as String? ?? milestone.id,
            title: resJson['title'] as String? ?? title,
            targetDate: resJson['targetDate'] != null
                ? DateTime.parse(resJson['targetDate'].toString())
                : targetDate,
            isRecurringAnnual: resJson['isRecurringAnnual'] as bool? ?? isRecurringAnnual,
            iconEmoji: resJson['iconEmoji'] as String? ?? iconEmoji,
            note: resJson['note'] as String? ?? note,
            category: resJson['category'] as String? ?? 'Anniversary',
          );
          _getList(coupleSpaceId).add(serverMilestone);
          return serverMilestone;
        }
      } catch (e, stackTrace) {
        // Fallback to local store on offline
        logError(e, stackTrace, context: 'AnniversaryDS.addMilestone');
      }
    }

    await Future.delayed(const Duration(milliseconds: 100));
    _getList(coupleSpaceId).add(milestone);
    return milestone;
  }

  @override
  Future<void> deleteMilestone(String milestoneId) async {
    if (_dio != null) {
      try {
        await _dio.delete('${ApiEndpoints.milestonesPath}/$milestoneId');
      } catch (e, stackTrace) {
        logError(e, stackTrace, context: 'AnniversaryDS.deleteMilestone');
      }
    }

    for (final list in _milestonesStore.values) {
      list.removeWhere((m) => m.id == milestoneId);
    }
  }
}
