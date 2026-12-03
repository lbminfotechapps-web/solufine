import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';

import '../../domain/entities/future_dealer_entity.dart';

import '../bloc/future_dealer_bloc.dart';
import '../bloc/future_dealer_event.dart';
import '../bloc/future_dealer_state.dart';

import '../widgets/future_dealer_card.dart';
import '../widgets/future_dealer_empty_view.dart';
import '../widgets/future_dealer_error_view.dart';

class FutureDealerPage extends StatefulWidget {
  const FutureDealerPage({super.key});

  @override
  State<FutureDealerPage> createState() =>
      _FutureDealerPageState();
}

class _FutureDealerPageState
    extends State<FutureDealerPage> {

  // =====================================================
  // VARIABLES
  // =====================================================

  Position? _currentPosition;

  bool _locationLoading = false;

  String? _locationError;

  // =====================================================
  // DEFAULT SEARCH KEYWORD
  //
  // USED INTERNALLY FOR API REQUEST
  // NOT DISPLAYED IN SEARCH TEXT FIELD
  // =====================================================

  static const String _defaultKeyword =
      'Fertilizer shops';

  // =====================================================
  // SEARCH RADIUS: 10 KM
  // =====================================================

  static const double _searchRadiusMeters =
      3000.0;

  // =====================================================
  // IMPORTANT: EMPTY SEARCH TEXT BY DEFAULT
  // =====================================================

  final TextEditingController _searchController =
      TextEditingController();

  String _activeKeyword = _defaultKeyword;

  // =====================================================
  // INITIALIZE
  // =====================================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // GET LOCATION AND LOAD DEFAULT LIST

      _getCurrentLocation();
    });
  }

  // =====================================================
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // =====================================================
  // GET CURRENT LOCATION
  // =====================================================

  Future<void> _getCurrentLocation() async {
    if (!mounted || _locationLoading) {
      return;
    }

    final bloc = context.read<FutureDealerBloc>();

    bloc.add(
      const ClearFutureDealers(),
    );

    setState(() {
      _locationLoading = true;
      _locationError = null;
      _currentPosition = null;
    });

    try {

      // =================================================
      // CHECK LOCATION SERVICE
      // =================================================

      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception(
          'Please enable GPS location.',
        );
      }

      // =================================================
      // CHECK LOCATION PERMISSION
      // =================================================

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {

        permission =
            await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw Exception(
          'Location permission denied.',
        );
      }

      if (permission ==
          LocationPermission.deniedForever) {
        throw Exception(
          'Allow location permission from app settings.',
        );
      }

      // =================================================
      // GET GPS COORDINATES
      // =================================================

      final position =
          await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _locationLoading = false;
      });

      // =================================================
      // AUTOMATICALLY LOAD DEFAULT FERTILIZER SHOPS
      //
      // SEARCH FIELD REMAINS EMPTY
      // =================================================

      _searchFutureDealers(
        keywordOverride: _activeKeyword,
        unfocus: false,
        force: true,
      );

    } catch (e) {

      if (!mounted) return;

      setState(() {
        _locationLoading = false;

        _locationError = e
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  // =====================================================
  // CHECK API LOADING
  // =====================================================

  bool _isApiLoading(
    FutureDealerState state,
  ) {
    return state.status ==
            FutureDealerStatus.loading ||
        state.status ==
            FutureDealerStatus.loadingMore;
  }

  // =====================================================
  // SEARCH FUTURE DEALERS
  // =====================================================

  void _searchFutureDealers({
    String? keywordOverride,
    bool unfocus = true,
    bool force = false,
  }) {

    if (!mounted || _locationLoading) {
      return;
    }

    final position = _currentPosition;

    if (position == null) {
      _showMessage(
        'Current location is unavailable.',
      );
      return;
    }

    final bloc = context.read<FutureDealerBloc>();

    // PREVENT REPEATED REQUESTS

    if (!force && _isApiLoading(bloc.state)) {
      return;
    }

    // =================================================
    // GET USER ENTERED KEYWORD
    // =================================================

    final String enteredKeyword =
        (keywordOverride ??
                _searchController.text)
            .trim();

    // =================================================
    // IF SEARCH TEXT IS EMPTY,
    // USE FERTILIZER SHOPS INTERNALLY
    // =================================================

    final String keyword =
        enteredKeyword.isEmpty
            ? _defaultKeyword
            : enteredKeyword;

    // =================================================
    // IMPORTANT:
    //
    // DO NOT SET _searchController.text = keyword;
    //
    // KEEP SEARCH FIELD EMPTY FOR DEFAULT LIST
    // =================================================

    if (unfocus) {
      FocusScope.of(context).unfocus();
    }

    setState(() {
      _activeKeyword = keyword;
    });

    // =================================================
    // DEBUG LOGS
    // =================================================

    debugPrint(
      '========== FUTURE DEALER SEARCH ==========',
    );

    debugPrint(
      'SEARCH TEXT: ${_searchController.text}',
    );

    debugPrint('API KEYWORD: $keyword');

    debugPrint(
      'LATITUDE: ${position.latitude}',
    );

    debugPrint(
      'LONGITUDE: ${position.longitude}',
    );

    debugPrint(
      'RADIUS: ${_searchRadiusMeters / 1000} KM',
    );

    debugPrint(
      '==========================================',
    );

    // =================================================
    // CALL BLOC
    // =================================================

    bloc.add(
      SearchFutureDealers(
        latitude: position.latitude,
        longitude: position.longitude,
        keyword: keyword,
        radius: _searchRadiusMeters,
      ),
    );
  }

  // =====================================================
  // RESET DEFAULT SEARCH
  // =====================================================

  void _resetDefaultSearch() {

    if (!mounted || _locationLoading) {
      return;
    }

    final bloc = context.read<FutureDealerBloc>();

    if (_isApiLoading(bloc.state)) {
      return;
    }

    // IMPORTANT: CLEAR SEARCH TEXT

    _searchController.clear();

    // LOAD DEFAULT FERTILIZER SHOP LIST

    _searchFutureDealers(
      keywordOverride: _defaultKeyword,
    );
  }

  // =====================================================
  // REFRESH CURRENT SEARCH
  // =====================================================

  void _refreshDealers() {

    if (!mounted || _locationLoading) {
      return;
    }

    final bloc = context.read<FutureDealerBloc>();

    if (_isApiLoading(bloc.state)) {
      return;
    }

    if (_currentPosition == null) {
      _getCurrentLocation();
      return;
    }

    _searchFutureDealers(
      keywordOverride: _activeKeyword,
      unfocus: false,
    );
  }

  // =====================================================
  // LOAD MORE
  // =====================================================

  void _loadMore() {

    if (!mounted || _locationLoading) {
      return;
    }

    final bloc = context.read<FutureDealerBloc>();

    if (!bloc.state.hasMore ||
        _isApiLoading(bloc.state)) {
      return;
    }

    bloc.add(
      const LoadMoreFutureDealers(),
    );
  }

  // =====================================================
  // STRICT 10 KM DISTANCE FILTER
  // =====================================================

  List<FutureDealerEntity> _getNearbyDealers(
    List<FutureDealerEntity> dealers,
  ) {

    final position = _currentPosition;

    if (position == null) {
      return [];
    }

    final List<FutureDealerEntity> nearbyDealers = [];

    final Set<String> addedPlaceIds = {};

    for (final dealer in dealers) {

      // VALIDATE DEALER LOCATION

      if (!dealer.latitude.isFinite ||
          !dealer.longitude.isFinite ||
          dealer.latitude.abs() > 90 ||
          dealer.longitude.abs() > 180) {
        continue;
      }

      // CALCULATE DISTANCE IN METRES

      final distance =
          Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        dealer.latitude,
        dealer.longitude,
      );

      // EXCLUDE SHOPS OUTSIDE 10 KM

      if (!distance.isFinite ||
          distance > _searchRadiusMeters) {
        continue;
      }

      // PREVENT DUPLICATE SHOPS

      if (dealer.placeId.isNotEmpty &&
          !addedPlaceIds.add(dealer.placeId)) {
        continue;
      }

      nearbyDealers.add(dealer);
    }

    // SORT NEAREST SHOP FIRST

    nearbyDealers.sort((a, b) {

      final distanceA =
          Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        a.latitude,
        a.longitude,
      );

      final distanceB =
          Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        b.latitude,
        b.longitude,
      );

      return distanceA.compareTo(distanceB);
    });

    return nearbyDealers;
  }

  // =====================================================
  // CALL DEALER
  // =====================================================

  Future<void> _callDealer(
    FutureDealerEntity dealer,
  ) async {

    final rawPhone =
        dealer.internationalMobileNo.isNotEmpty
            ? dealer.internationalMobileNo
            : dealer.mobileNo;

    final phone = rawPhone.replaceAll(
      RegExp(r'[^0-9+]'),
      '',
    );

    if (!RegExp(r'^\+?\d+$').hasMatch(phone)) {
      _showMessage(
        'Phone number is unavailable.',
      );
      return;
    }

    final uri = Uri(
      scheme: 'tel',
      path: phone,
    );

    try {

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        _showMessage(
          'Unable to open phone dialer.',
        );
      }

    } catch (e) {

      _showMessage(
        'Unable to open phone dialer.',
      );
    }
  }

  // =====================================================
  // OPEN GOOGLE MAPS DIRECTIONS
  // =====================================================

  Future<void> _openDirections(
    FutureDealerEntity dealer,
  ) async {

    if (!dealer.latitude.isFinite ||
        !dealer.longitude.isFinite ||
        dealer.latitude.abs() > 90 ||
        dealer.longitude.abs() > 180) {

      _showMessage(
        'Shop location is unavailable.',
      );
      return;
    }

    final uri = Uri.https(
      'www.google.com',
      '/maps/dir/',
      {
        'api': '1',

        'destination':
            '${dealer.latitude},${dealer.longitude}',

        if (dealer.placeId.isNotEmpty)
          'destination_place_id':
              dealer.placeId,

        'travelmode': 'driving',
      },
    );

    try {

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        _showMessage(
          'Unable to open Google Maps.',
        );
      }

    } catch (e) {

      _showMessage(
        'Unable to open Google Maps.',
      );
    }
  }

  // =====================================================
  // SELECT DEALER
  // =====================================================

  void _selectDealer(FutureDealerEntity dealer) {
    context.pop(dealer);
  }

  // =====================================================
  // SHOW MESSAGE
  // =====================================================

  void _showMessage(String message) {

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,

        margin: const EdgeInsets.all(16),

        content: Text(
          message,
          style: AppTextStyles.body,
        ),

        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(12.r),
        ),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor:
          context.backgroundColor,

      appBar: CustomAppBar(
        title: 'Future Dealer',
        showBackButton: true,
        onBackTap: () => context.pop(),
      ),

      body: SafeArea(

        child: BlocConsumer<
            FutureDealerBloc,
            FutureDealerState>(

          listener: (context, state) {

            if (state.errorMessage.isNotEmpty &&
                state.status ==
                    FutureDealerStatus.success) {

              _showMessage(
                state.errorMessage,
              );
            }
          },

          builder: (context, state) {

            final nearbyDealers =
                _getNearbyDealers(
              state.dealers,
            );

            return Column(

              children: [

                // SEARCH TEXT FIELD

                _buildSearchSection(state),

                // LOCATION AND RADIUS

              //  _buildLocationSection(state),

                // SHOP LIST

                Expanded(
                  child: _buildBody(
                    state,
                    nearbyDealers,
                  ),
                ),

                // // GOOGLE MAPS ATTRIBUTION

                // if (nearbyDealers.isNotEmpty)
                //   _buildGoogleAttribution(),
              ],
            );
          },
        ),
      ),
    );
  }

  // =====================================================
  // SEARCH SECTION
  // =====================================================

  Widget _buildSearchSection(
    FutureDealerState state,
  ) {

    final isLoading =
        _locationLoading ||
        _isApiLoading(state);

    final isEnabled =
        _currentPosition != null &&
        !isLoading;

    return Padding(

      padding: EdgeInsets.fromLTRB(
        14.w,
        12.h,
        14.w,
        6.h,
      ),

      child: Container(

        decoration: BoxDecoration(

          color: context.backgroundColor,

          borderRadius:
              BorderRadius.circular(12.r),

          border: Border.all(
            color: context.appPrimary.withValues(
              alpha: 0.20,
            ),
          ),
        ),

        child: TextField(

          controller: _searchController,

          enabled: isEnabled,

          textInputAction:
              TextInputAction.search,

          onSubmitted: (_) {

            if (isEnabled) {
              _searchFutureDealers();
            }
          },

          style: TextStyle(
            fontSize: 13.sp,
            color: context.appOnCard,
            fontWeight: FontWeight.w500,
          ),

          decoration: InputDecoration(

            // =========================================
            // DEFAULT SEARCH FIELD HINT
            // =========================================

            hintText: 'Search shop name...',

            hintStyle: TextStyle(
              fontSize: 12.sp,
              color: context.appSubText,
            ),

            prefixIcon: Icon(
              Icons.storefront_outlined,
              color: context.appPrimary,
              size: 21.sp,
            ),

            contentPadding:
                EdgeInsets.symmetric(
              horizontal: 12.w,
              vertical: 13.h,
            ),

            border: InputBorder.none,

            // =========================================
            // CLEAR AND SEARCH BUTTONS
            // =========================================

            suffixIcon:
                ValueListenableBuilder<
                    TextEditingValue>(

              valueListenable:
                  _searchController,

              builder: (context, value, child) {

                return Row(

                  mainAxisSize:
                      MainAxisSize.min,

                  children: [

                    // =================================
                    // CLEAR BUTTON
                    //
                    // DISPLAY ONLY WHEN TEXT EXISTS
                    // =================================

                    if (value.text.isNotEmpty)

                      IconButton(
                        tooltip: 'Clear search',

                        onPressed: isEnabled
                            ? _resetDefaultSearch
                            : null,

                        icon: Icon(
                          Icons.close_rounded,
                          size: 19.sp,
                          color: context.appSubText,
                        ),
                      ),

                    // =================================
                    // SEARCH BUTTON
                    // =================================

                    Padding(

                      padding: EdgeInsets.only(
                        right: 6.w,
                      ),

                      child: Material(

                        color: isEnabled

                            ? context.appPrimary

                            : context.appPrimary
                                .withValues(
                                  alpha: 0.40,
                                ),

                        borderRadius:
                            BorderRadius.circular(
                          8.r,
                        ),

                        child: IconButton(

                          tooltip: 'Search',

                          onPressed: isEnabled
                              ? () =>
                                  _searchFutureDealers()
                              : null,

                          constraints:
                              BoxConstraints(
                            minWidth: 38.w,
                            minHeight: 36.h,
                          ),

                          padding: EdgeInsets.zero,

                          icon: state.status ==
                                  FutureDealerStatus.loading

                              ? SizedBox(

                                  width: 17.w,
                                  height: 17.w,

                                  child:
                                      const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )

                              : Icon(
                                  Icons.search_rounded,
                                  size: 21.sp,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // LOCATION AND RADIUS
  // =====================================================

  Widget _buildLocationSection(
    FutureDealerState state,
  ) {

    final isLoading =
        _locationLoading ||
        _isApiLoading(state);

    return Padding(

      padding: EdgeInsets.fromLTRB(
        16.w,
        4.h,
        16.w,
        8.h,
      ),

      child: Row(

        children: [

          Icon(
            Icons.my_location_rounded,
            color: context.appPrimary,
            size: 18.sp,
          ),

          SizedBox(width: 7.w),

          Expanded(

            child: Column(

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  'Current Location',

                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: context.appOnCard,
                  ),
                ),

                SizedBox(height: 3.h),

                Text(
                  _locationLoading

                      ? 'Getting location...'

                      : _currentPosition != null

                          ? 'Location detected'

                          : 'Location unavailable',

                  style: TextStyle(

                    fontSize: 10.sp,

                    color: _currentPosition != null
                        ? Colors.green
                        : context.appSubText,
                  ),
                ),
              ],
            ),
          ),

          // =============================================
          // RADIUS INDICATOR
          // =============================================

          Container(

            padding: EdgeInsets.symmetric(
              horizontal: 10.w,
              vertical: 6.h,
            ),

            decoration: BoxDecoration(

              color: context.appPrimary
                  .withValues(alpha: 0.08),

              borderRadius:
                  BorderRadius.circular(8.r),
            ),

            child: Row(

              mainAxisSize: MainAxisSize.min,

              children: [

                Icon(
                  Icons.radar_rounded,
                  size: 15.sp,
                  color: context.appPrimary,
                ),

                SizedBox(width: 5.w),

                Text(
                  '${(_searchRadiusMeters / 1000).toStringAsFixed(0)} KM',

                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: context.appPrimary,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(width: 4.w),

          // =============================================
          // REFRESH GPS
          // =============================================

          IconButton(

            tooltip: 'Refresh location',

            onPressed: isLoading
                ? null
                : _getCurrentLocation,

            icon: Icon(
              Icons.refresh_rounded,
              color: context.appPrimary,
              size: 21.sp,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BUILD BODY
  // =====================================================

  Widget _buildBody(
    FutureDealerState state,
    List<FutureDealerEntity> dealers,
  ) {

    // ===================================================
    // LOCATION LOADING
    // ===================================================

    if (_locationLoading) {

      return _buildLoading(
        'Getting current location...',
      );
    }

    // ===================================================
    // LOCATION ERROR
    // ===================================================

    if (_locationError != null) {

      return FutureDealerErrorView(

        message: _locationError!,

        onRetry: _getCurrentLocation,
      );
    }

    // ===================================================
    // API LOADING
    // ===================================================

    if (state.status ==
        FutureDealerStatus.loading) {

      return _buildLoading(

        _activeKeyword == _defaultKeyword

            ? 'Loading nearby fertilizer shops...'

            : 'Searching $_activeKeyword...',
      );
    }

    // ===================================================
    // API ERROR
    // ===================================================

    if (state.status ==
        FutureDealerStatus.failure) {

      return FutureDealerErrorView(

        message: state.errorMessage,

        onRetry: () {

          _searchFutureDealers(
            keywordOverride: _activeKeyword,
          );
        },
      );
    }

    // ===================================================
    // INITIAL STATE
    // ===================================================

    if (state.status ==
        FutureDealerStatus.initial) {

      return const FutureDealerEmptyView(

        title: 'Future Dealers',

        message:
            'Find nearby agricultural shops.',
      );
    }

    // ===================================================
    // EMPTY RESULT
    // ===================================================

    if (dealers.isEmpty) {

      if (state.status ==
          FutureDealerStatus.loadingMore) {

        return _buildLoading(
          'Searching more shops...',
        );
      }

      return FutureDealerEmptyView(

        title: 'No Shops Found',

        message: state.hasMore

            ? 'More Google results are available.'

            : 'No matching shops found within 10 km. Try another keyword.',

        buttonText: state.hasMore

            ? 'Load More Shops'

            : _activeKeyword != _defaultKeyword

                ? 'Show Default Shops'

                : 'Retry',

        onPressed: state.hasMore

            ? _loadMore

            : _activeKeyword != _defaultKeyword

                ? _resetDefaultSearch

                : _refreshDealers,
      );
    }

    // ===================================================
    // SUCCESS RESULT
    // ===================================================

    return Column(

      children: [

        // ===============================================
        // RESULT HEADER
        // ===============================================

        _buildResultHeader(
          state,
          dealers.length,
        ),

        // ===============================================
        // DEALER LIST
        // ===============================================

        Expanded(

          child: ListView.separated(

            padding: EdgeInsets.fromLTRB(
              14.w,
              4.h,
              14.w,
              14.h,
            ),

            itemCount:

                dealers.length +

                (state.hasMore ? 1 : 0),

            separatorBuilder:
                (context, index) {

              return SizedBox(
                height: 10.h,
              );
            },

            itemBuilder:
                (context, index) {

              // =========================================
              // LOAD MORE BUTTON
              // =========================================

              if (index == dealers.length) {

                return _buildLoadMoreButton(
                  state,
                );
              }

              // =========================================
              // DEALER CARD
              // =========================================

              final dealer = dealers[index];

              return FutureDealerCard(

                dealer: dealer,

                onSelect: () =>
                    _selectDealer(dealer),

                onDirections: () =>
                    _openDirections(dealer),

                onCall: () =>
                    _callDealer(dealer),
              );
            },
          ),
        ),
      ],
    );
  }

  // =====================================================
  // RESULT HEADER
  // =====================================================

  Widget _buildResultHeader(
    FutureDealerState state,
    int dealerCount,
  ) {

    return Padding(

      padding: EdgeInsets.symmetric(
        horizontal: 16.w,
        vertical: 8.h,
      ),

      child: Row(

        children: [

          Icon(
            Icons.storefront_outlined,
            color: context.appPrimary,
            size: 20.sp,
          ),

          SizedBox(width: 7.w),

          Expanded(

            child: Column(

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                // DEFAULT OR SEARCH RESULT TITLE

                Text(

                  _activeKeyword == _defaultKeyword

                      ? 'Nearby Fertilizer Shops'

                      : 'Search Results',

                  maxLines: 1,

                  overflow:
                      TextOverflow.ellipsis,

                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: context.appOnCard,
                  ),
                ),

                SizedBox(height: 3.h),

                Text(
                  'Within 3 km',

                  style: TextStyle(
                    fontSize: 10.sp,
                    color: context.appSubText,
                  ),
                ),
              ],
            ),
          ),

          // =============================================
          // RESULT COUNT
          // =============================================

          Container(

            padding: EdgeInsets.symmetric(
              horizontal: 10.w,
              vertical: 6.h,
            ),

            decoration: BoxDecoration(

              color: context.appPrimary
                  .withValues(alpha: 0.08),

              borderRadius:
                  BorderRadius.circular(8.r),
            ),

            child: Text(
              '$dealerCount Shops',

              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: context.appPrimary,
              ),
            ),
          ),

          SizedBox(width: 4.w),

          // REFRESH CURRENT LIST

          IconButton(

            tooltip: 'Refresh shops',

            onPressed: _isApiLoading(state)
                ? null
                : _refreshDealers,

            icon: Icon(
              Icons.refresh_rounded,
              color: context.appPrimary,
              size: 19.sp,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // LOAD MORE BUTTON
  // =====================================================

  Widget _buildLoadMoreButton(
    FutureDealerState state,
  ) {

    final loadingMore =
        state.status ==
            FutureDealerStatus.loadingMore;

    return Padding(

      padding: EdgeInsets.symmetric(
        vertical: 8.h,
      ),

      child: Center(

        child: OutlinedButton.icon(

          onPressed:
              loadingMore ? null : _loadMore,

          icon: loadingMore

              ? SizedBox(

                  height: 17.w,

                  width: 17.w,

                  child:
                      const CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )

              : const Icon(
                  Icons.expand_more_rounded,
                ),

          label: Text(

            loadingMore

                ? 'Loading more shops...'

                : 'Load More Shops',
          ),

          style: OutlinedButton.styleFrom(

            foregroundColor:
                context.appPrimary,

            side: BorderSide(
              color: context.appPrimary,
            ),

            padding: EdgeInsets.symmetric(
              horizontal: 18.w,
              vertical: 10.h,
            ),

            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(10.r),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // LOADING VIEW
  // =====================================================

  Widget _buildLoading(String message) {

    return Center(

      child: Column(

        mainAxisSize: MainAxisSize.min,

        children: [

          CircularProgressIndicator(
            color: context.appPrimary,
          ),

          SizedBox(height: 14.h),

          Padding(

            padding: EdgeInsets.symmetric(
              horizontal: 20.w,
            ),

            child: Text(

              message,

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 12.sp,
                color: context.appSubText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // GOOGLE MAPS ATTRIBUTION
  // =====================================================

  Widget _buildGoogleAttribution() {

    return Container(

      width: double.infinity,

      padding: EdgeInsets.all(8.w),

      color: context.backgroundColor,

      child: Text(

        'Google Maps',

        textAlign: TextAlign.center,

        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: context.appSubText,
        ),
      ),
    );
  }
}