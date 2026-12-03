import 'package:equatable/equatable.dart';

abstract class FutureDealerEvent extends Equatable {
  const FutureDealerEvent();

  @override
  List<Object?> get props => [];
}

// =====================================================
// SEARCH FUTURE DEALERS
// =====================================================

class SearchFutureDealers extends FutureDealerEvent {

  final double latitude;
  final double longitude;
  final String keyword;
  final double radius;

  const SearchFutureDealers({
    required this.latitude,
    required this.longitude,
    required this.keyword,
    required this.radius,
  });

  @override
  List<Object?> get props => [
    latitude,
    longitude,
    keyword,
    radius,
  ];
}

// =====================================================
// LOAD MORE DEALERS
// =====================================================

class LoadMoreFutureDealers extends FutureDealerEvent {
  const LoadMoreFutureDealers();
}

// =====================================================
// CLEAR DEALERS
// =====================================================

class ClearFutureDealers extends FutureDealerEvent {
  const ClearFutureDealers();
}