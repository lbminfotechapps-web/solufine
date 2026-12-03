import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain/entities/future_dealer_entity.dart';

import '../../domain/usecases/get_future_dealers.dart';

import 'future_dealer_event.dart';
import 'future_dealer_state.dart';

class FutureDealerBloc
    extends Bloc<FutureDealerEvent, FutureDealerState> {

  final GetFutureDealers getFutureDealers;

  int _requestId = 0;

  FutureDealerBloc({
    required this.getFutureDealers,
  }) : super(const FutureDealerState()) {

    on<SearchFutureDealers>(
      _onSearchFutureDealers,
    );

    on<LoadMoreFutureDealers>(
      _onLoadMoreFutureDealers,
    );

    on<ClearFutureDealers>(
      _onClearFutureDealers,
    );
  }

  // =====================================================
  // SEARCH FUTURE DEALERS
  // =====================================================

  Future<void> _onSearchFutureDealers(
    SearchFutureDealers event,
    Emitter<FutureDealerState> emit,
  ) async {

    final requestId = ++_requestId;

    emit(
      state.copyWith(
        status: FutureDealerStatus.loading,

        dealers: const [],

        errorMessage: '',

        latitude: event.latitude,

        longitude: event.longitude,

        searchKeyword: event.keyword,

        radius: event.radius,

        nextPageToken: '',
      ),
    );

    try {

      if (!event.latitude.isFinite ||
          !event.longitude.isFinite ||
          event.latitude.abs() > 90 ||
          event.longitude.abs() > 180 ||
          !event.radius.isFinite ||
          event.radius <= 0 ||
          event.radius > 50000 ||
          event.keyword.trim().isEmpty) {

        throw Exception(
          'Invalid search parameters',
        );
      }

      final result = await getFutureDealers(
        latitude: event.latitude,

        longitude: event.longitude,

        keyword: event.keyword,

        radius: event.radius,
      );

      if (requestId != _requestId ||
          emit.isDone) {
        return;
      }

      final dealers = _attachDealerDistances(
        dealers: result.dealers,

        latitude: event.latitude,

        longitude: event.longitude,
        radius: event.radius,
      );

      debugPrint(
        'FUTURE DEALER COUNT: '
        '${dealers.length}',
      );

      emit(
        state.copyWith(
          status: FutureDealerStatus.success,

          dealers: dealers,

          nextPageToken: result.nextPageToken,

          errorMessage: '',
        ),
      );

    } catch (e) {

      if (requestId != _requestId ||
          emit.isDone) {
        return;
      }

      emit(
        state.copyWith(
          status: FutureDealerStatus.failure,

          dealers: const [],

          errorMessage: _errorText(e),

          nextPageToken: '',
        ),
      );
    }
  }

  // =====================================================
  // LOAD MORE DEALERS
  // =====================================================

  Future<void> _onLoadMoreFutureDealers(
    LoadMoreFutureDealers event,
    Emitter<FutureDealerState> emit,
  ) async {

    if (!state.hasMore ||
        state.status ==
            FutureDealerStatus.loading ||
        state.status ==
            FutureDealerStatus.loadingMore) {
      return;
    }

    final requestId = _requestId;

    final previousState = state;

    emit(
      state.copyWith(
        status: FutureDealerStatus.loadingMore,

        errorMessage: '',
      ),
    );

    try {

      final result = await getFutureDealers(

        latitude: previousState.latitude,

        longitude: previousState.longitude,

        keyword: previousState.searchKeyword,

        radius: previousState.radius,

        pageToken: previousState.nextPageToken,
      );

      if (requestId != _requestId ||
          emit.isDone) {
        return;
      }

      final mergedDealers = [
        ...previousState.dealers,

        ...result.dealers,
      ];

      final dealers = _attachDealerDistances(

        dealers: mergedDealers,

        latitude: previousState.latitude,

        longitude: previousState.longitude,
        radius: previousState.radius,
      );

      // Prevent repeatedly requesting the same token.
      final nextToken =
          result.nextPageToken ==
                  previousState.nextPageToken
              ? ''
              : result.nextPageToken;

      emit(
        state.copyWith(
          status: FutureDealerStatus.success,

          dealers: dealers,

          nextPageToken: nextToken,

          errorMessage: '',
        ),
      );

    } catch (e) {

      if (requestId != _requestId ||
          emit.isDone) {
        return;
      }

      // Keep existing shops if pagination fails.

      emit(
        previousState.copyWith(
          status: FutureDealerStatus.success,

          errorMessage: _errorText(e),
        ),
      );
    }
  }

  // =====================================================
  // ATTACH DEALER DISTANCES
  // =====================================================

  List<FutureDealerEntity> _attachDealerDistances({
    required List<FutureDealerEntity> dealers,
    required double latitude,
    required double longitude,
    required double radius,
  }) {
    final uniqueDealers = <String, FutureDealerEntity>{};
    for (final dealer in dealers) {
      final hasCoordinates =
          dealer.latitude.abs() <= 90 && dealer.longitude.abs() <= 180;
      final distance = hasCoordinates
          ? Geolocator.distanceBetween(
              latitude,
              longitude,
              dealer.latitude,
              dealer.longitude,
            )
          : double.nan;

      if (distance <= radius) {
        uniqueDealers[dealer.placeId] = dealer.copyWith(distance: distance);
      }
    }
    return uniqueDealers.values.toList();
  }

  // =====================================================
  // CLEAR FUTURE DEALERS
  // =====================================================

  void _onClearFutureDealers(
    ClearFutureDealers event,
    Emitter<FutureDealerState> emit,
  ) {

    _requestId++;

    emit(const FutureDealerState());
  }

  String _errorText(Object error) {

    return error.toString().replaceFirst(
      'Exception: ',
      '',
    );
  }
}