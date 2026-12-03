import '../entities/future_dealer_response_entity.dart';

abstract class FutureDealerRepository {

  Future<FutureDealerResponseEntity> getFutureDealers({
    required double latitude,
    required double longitude,
    required String keyword,
    required double radius,
    String pageToken = '',
  });
}