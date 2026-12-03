import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:solufine/core/theme/app_dynamic_colors.dart';

import 'package:solufine/core/theme/typography/app_text_styles.dart';

class FutureDealerSearchBar extends StatelessWidget {

  final TextEditingController controller;

  final double radius;

  final bool loading;

  final bool locationLoading;

  final bool locationAvailable;

  final VoidCallback onSearch;

  final VoidCallback onRefreshLocation;

  final ValueChanged<double?> onRadiusChanged;

  const FutureDealerSearchBar({
    super.key,

    required this.controller,

    required this.radius,

    required this.loading,

    required this.locationLoading,

    required this.locationAvailable,

    required this.onSearch,

    required this.onRefreshLocation,

    required this.onRadiusChanged,
  });

  @override
  Widget build(BuildContext context) {

    return Container(

      margin: EdgeInsets.fromLTRB(
        14.w, 12.h, 14.w, 8.h,
      ),

      padding: EdgeInsets.all(13.w),

      decoration: BoxDecoration(

        color: context.appCard,

        borderRadius:
            BorderRadius.circular(15.r),

        border: Border.all(
          color: context.appBorder,
        ),
      ),

      child: Column(

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Row(
            children: [

              Icon(
                Icons.storefront_rounded,

                color: context.appPrimary,

                size: 21.sp,
              ),

              SizedBox(width: 8.w),

              Expanded(
                child: Text(
                  'Find Nearby Agricultural Shops',

                  style:
                      AppTextStyles.labelLarge.copyWith(
                    color: context.appOnCard,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 12.h),

          // SEARCH TEXT FIELD

          TextField(

            controller: controller,

            enabled: !loading,

            textInputAction:
                TextInputAction.search,

            onSubmitted: (_) {

              if (!loading &&
                  locationAvailable) {
                onSearch();
              }
            },

            style: AppTextStyles.input,

            decoration: InputDecoration(

              hintText:
                  'Search Krushi Seva Kendra',

              hintStyle:
                  AppTextStyles.inputHint,

              filled: true,

              fillColor:
                  context.appInputBackground,

              prefixIcon: Icon(

                Icons.search_rounded,

                color: context.appPrimary,
              ),

              suffixIcon: IconButton(

                onPressed:
                    loading ? null : controller.clear,

                icon: Icon(
                  Icons.close_rounded,

                  color: context.appSubText,
                ),
              ),

              border: OutlineInputBorder(

                borderRadius:
                    BorderRadius.circular(12.r),

                borderSide:
                    BorderSide.none,
              ),

              contentPadding:
                  EdgeInsets.symmetric(
                horizontal: 12.w,

                vertical: 13.h,
              ),
            ),
          ),

          SizedBox(height: 12.h),

          // LOCATION AND RADIUS

          Row(
            children: [

              Container(

                padding: EdgeInsets.all(9.w),

                decoration: BoxDecoration(

                  color:
                      context.appPrimary.withValues(
                    alpha: 0.08,
                  ),

                  borderRadius:
                      BorderRadius.circular(10.r),
                ),

                child: Icon(

                  Icons.my_location_rounded,

                  color: context.appPrimary,

                  size: 19.sp,
                ),
              ),

              SizedBox(width: 8.w),

              Expanded(

                child: Column(

                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      'Current Location',

                      style: TextStyle(
                        fontSize: 11.sp,

                        fontWeight:
                            FontWeight.w600,

                        color: context.appOnCard,
                      ),
                    ),

                    SizedBox(height: 3.h),

                    Text(

                      locationLoading
                          ? 'Getting location...'
                          : locationAvailable
                              ? 'Location detected'
                              : 'Location unavailable',

                      style: TextStyle(

                        fontSize: 10.sp,

                        color: locationAvailable
                            ? context.appPrimary
                            : context.appSubText,
                      ),
                    ),
                  ],
                ),
              ),

              // RADIUS DROPDOWN

              Container(

                padding: EdgeInsets.symmetric(
                  horizontal: 8.w,

                  vertical: 2.h,
                ),

                decoration: BoxDecoration(

                  borderRadius:
                      BorderRadius.circular(9.r),

                  border: Border.all(
                    color: context.appBorder,
                  ),
                ),

                child: DropdownButtonHideUnderline(

                  child: DropdownButton<double>(

                    value: radius,

                    isDense: true,

                    dropdownColor:
                        context.appCard,

                    icon: Icon(

                      Icons.keyboard_arrow_down,

                      color: context.appPrimary,

                      size: 18.sp,
                    ),

                    style: TextStyle(

                      fontSize: 12.sp,

                      color: context.appOnCard,

                      fontWeight:
                          FontWeight.w600,
                    ),

                    items: const [

                      DropdownMenuItem(
                        value: 1000.0,
                        child: Text('1 km'),
                      ),

                      DropdownMenuItem(
                        value: 2000.0,
                        child: Text('2 km'),
                      ),

                      DropdownMenuItem(
                        value: 5000.0,
                        child: Text('5 km'),
                      ),

                      DropdownMenuItem(
                        value: 10000.0,
                        child: Text('10 km'),
                      ),

                      DropdownMenuItem(
                        value: 20000.0,
                        child: Text('20 km'),
                      ),

                      DropdownMenuItem(
                        value: 50000.0,
                        child: Text('50 km'),
                      ),
                    ],

                    onChanged: loading
                        ? null
                        : onRadiusChanged,
                  ),
                ),
              ),

              IconButton(

                tooltip: 'Refresh location',

                onPressed: loading
                    ? null
                    : onRefreshLocation,

                icon: Icon(

                  Icons.gps_fixed_rounded,

                  color: context.appPrimary,
                ),
              ),
            ],
          ),

          SizedBox(height: 12.h),

          // SEARCH BUTTON

          SizedBox(

            width: double.infinity,

            height: 44.h,

            child: ElevatedButton.icon(

              onPressed:
                  loading || !locationAvailable
                      ? null
                      : onSearch,

              icon: loading
                  ? SizedBox(

                      width: 17.w,
                      height: 17.w,

                      child:
                          const CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      Icons.search_rounded,
                      size: 20.sp,
                    ),

              label: Text(

                loading
                    ? 'Please wait...'
                    : 'Search Future Dealers',

                style: TextStyle(
                  fontSize: 13.sp,

                  fontWeight: FontWeight.w600,
                ),
              ),

              style: ElevatedButton.styleFrom(

                backgroundColor:
                    context.appPrimary,

                foregroundColor:
                    context.appOnPrimary,

                elevation: 0,

                shape: RoundedRectangleBorder(

                  borderRadius:
                      BorderRadius.circular(11.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}