import 'future_dealer_entity.dart';

class FutureDealerResponseEntity {
  final List<FutureDealerEntity> dealers;
  final String nextPageToken;

  const FutureDealerResponseEntity({
    required this.dealers,
    required this.nextPageToken,
  });

  bool get hasMore => nextPageToken.isNotEmpty;
}