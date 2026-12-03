import '../entities/future_dealer_response_entity.dart';
import '../repositories/future_dealer_repository.dart';

class GetFutureDealers {
  final FutureDealerRepository repository;

  GetFutureDealers(this.repository);

  Future<FutureDealerResponseEntity> call({
    required double latitude,
    required double longitude,
    required String keyword,
    required double radius,
    String pageToken = '',
  }) {
    return repository.getFutureDealers(
      latitude: latitude,
      longitude: longitude,
      keyword: keyword,
      radius: radius,
      pageToken: pageToken,
    );
  }
}