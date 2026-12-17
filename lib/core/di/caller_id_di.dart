import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'package:solufine/core/caller_id/caller_id_service.dart';
import 'package:solufine/core/caller_id/caller_id_navigation.dart';
import 'package:solufine/core/caller_id/dealer_caller_lookup.dart';

import 'package:solufine/features/dealer/presentation/bloc/dealerlist_bloc.dart';

final _sl = GetIt.instance;

Future<void> initCallerIdDi() async {
  debugPrint('[CALLER DI] Registration started');

  if (!_sl.isRegistered<DealerListBloc>()) {
    throw StateError(
      'Register DealerListBloc before initCallerIdDi()',
    );
  }

  if (!_sl.isRegistered<DealerCallerLookup>()) {
    _sl.registerLazySingleton<DealerCallerLookup>(
      () => DealerCallerLookup(
        createBloc: () => _sl<DealerListBloc>(),
        exactSearchVerified: false,
      ),
    );
  }

  if (!_sl.isRegistered<CallerIdService>()) {
    _sl.registerLazySingleton<CallerIdService>(
      () => CallerIdService(
        lookup: _sl<DealerCallerLookup>(),
      ),
    );
  }

  if (!_sl.isRegistered<CallerIdNavigation>()) {
    _sl.registerLazySingleton<CallerIdNavigation>(
      () => CallerIdNavigation(
        service: _sl<CallerIdService>(),
      ),
    );
  }

  debugPrint('[CALLER DI] Registration completed');
}