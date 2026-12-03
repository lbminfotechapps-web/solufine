import '../../domain/entities/future_dealer_response_entity.dart';

import '../../domain/repositories/future_dealer_repository.dart';

import '../datasources/future_dealer_remote_datasource.dart';

class FutureDealerRepositoryImpl
    implements FutureDealerRepository {

  final FutureDealerRemoteDatasource remoteDatasource;

  FutureDealerRepositoryImpl({
    required this.remoteDatasource,
  });

  @override
  Future<FutureDealerResponseEntity> getFutureDealers({
    required double latitude,
    required double longitude,
    required String keyword,
    required double radius,
    String pageToken = '',
  }) {

    return remoteDatasource.getFutureDealers(
      latitude: latitude,
      longitude: longitude,
      keyword: keyword,
      radius: radius,
      pageToken: pageToken,
    );
  }
}