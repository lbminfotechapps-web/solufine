import 'package:equatable/equatable.dart';

import '../../domain/entities/future_dealer_entity.dart';

enum FutureDealerStatus {
  initial,
  locationLoading,
  loading,
  success,
  failure,
  loadingMore,
}

class FutureDealerState extends Equatable {

  final FutureDealerStatus status;

  final List<FutureDealerEntity> dealers;

  final String errorMessage;

  final String searchKeyword;

  final double radius;

  final double latitude;

  final double longitude;

  final String nextPageToken;

  const FutureDealerState({
    this.status = FutureDealerStatus.initial,

    this.dealers = const [],

    this.errorMessage = '',

    this.searchKeyword = 'Krushi Seva Kendra',

    this.radius = 5000,

    this.latitude = 0,

    this.longitude = 0,

    this.nextPageToken = '',
  });

  bool get hasMore =>
      nextPageToken.isNotEmpty;

  FutureDealerState copyWith({
    FutureDealerStatus? status,

    List<FutureDealerEntity>? dealers,

    String? errorMessage,

    String? searchKeyword,

    double? radius,

    double? latitude,

    double? longitude,

    String? nextPageToken,
  }) {

    return FutureDealerState(

      status:
          status ?? this.status,

      dealers:
          dealers ?? this.dealers,

      errorMessage:
          errorMessage ?? this.errorMessage,

      searchKeyword:
          searchKeyword ?? this.searchKeyword,

      radius:
          radius ?? this.radius,

      latitude:
          latitude ?? this.latitude,

      longitude:
          longitude ?? this.longitude,

      nextPageToken:
          nextPageToken ?? this.nextPageToken,
    );
  }

  @override
  List<Object?> get props => [
    status,
    dealers,
    errorMessage,
    searchKeyword,
    radius,
    latitude,
    longitude,
    nextPageToken,
  ];
}