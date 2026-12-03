import 'package:flutter/material.dart';

import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:url_launcher/url_launcher.dart';

import 'package:solufine/core/theme/app_dynamic_colors.dart';

import '../../domain/entities/future_dealer_entity.dart';

class FutureDealerCard extends StatelessWidget {

  final FutureDealerEntity dealer;

  final VoidCallback onSelect;

  final VoidCallback onDirections;

  final VoidCallback onCall;

  const FutureDealerCard({
    super.key,

    required this.dealer,

    required this.onSelect,

    required this.onDirections,

    required this.onCall,
  });

  String get _distance {
    if (!dealer.distance.isFinite) return 'Distance unavailable';

    if (dealer.distance < 1000) {

      return '${dealer.distance.toStringAsFixed(0)} m';
    }

    return '${(dealer.distance / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {

    return Container(

      padding: EdgeInsets.all(13.w),

      decoration: BoxDecoration(

        color: context.appCard,

        borderRadius:
            BorderRadius.circular(15.r),

        border: Border.all(
          color: context.appBorder,
        ),

        boxShadow: [

          BoxShadow(

            color: Colors.black.withValues(
              alpha: 0.035,
            ),

            blurRadius: 8,

            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Column(

        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          // ============================================
          // SHOP HEADER
          // ============================================

          Row(

            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Container(

                width: 45.w,

                height: 45.w,

                decoration: BoxDecoration(

                  color:
                      context.appPrimary.withValues(
                    alpha: 0.09,
                  ),

                  borderRadius:
                      BorderRadius.circular(11.r),
                ),

                child: Icon(

                  Icons.storefront_rounded,

                  color: context.appPrimary,

                  size: 25.sp,
                ),
              ),

              SizedBox(width: 10.w),

              Expanded(

                child: Column(

                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(

                      dealer.shopName.isEmpty
                          ? 'Unnamed Shop'
                          : dealer.shopName,

                      style: TextStyle(

                        fontSize: 14.sp,

                        fontWeight:
                            FontWeight.w700,

                        color: context.appOnCard,
                      ),
                    ),

                    SizedBox(height: 4.h),

                    // Text(

                    //   dealer.shopType,

                    //   style: TextStyle(

                    //     fontSize: 11.sp,

                    //     color: context.appSubText,
                    //   ),
                    // ),

                    // SizedBox(height: 5.h),

                    // if (dealer.rating != null)

                    //   Row(
                    //     children: [

                    //       Icon(
                    //         Icons.star_rounded,

                    //         color: Colors.amber,

                    //         size: 17.sp,
                    //       ),

                    //       SizedBox(width: 3.w),

                    //       Text(

                    //         '${dealer.rating!.toStringAsFixed(1)} '
                    //         '(${dealer.reviewCount})',

                    //         style: TextStyle(

                    //           fontSize: 11.sp,

                    //           fontWeight:
                    //               FontWeight.w600,

                    //           color:
                    //               context.appOnCard,
                    //         ),
                    //       ),
                    //     ],
                    //   )

                    // else

                    //   Text(

                    //     'Rating not available',

                    //     style: TextStyle(

                    //       fontSize: 10.sp,

                    //       color:
                    //           context.appSubText,
                    //     ),
                    //   ),
                  ],
                ),
              ),

              SizedBox(width: 5.w),

              Container(

                padding: EdgeInsets.symmetric(

                  horizontal: 8.w,

                  vertical: 5.h,
                ),

                decoration: BoxDecoration(

                  color:
                      context.appPrimary.withValues(
                    alpha: 0.08,
                  ),

                  borderRadius:
                      BorderRadius.circular(7.r),
                ),

                child: Text(

                  _distance,

                  style: TextStyle(

                    fontSize: 10.sp,

                    fontWeight: FontWeight.w600,

                    color: context.appPrimary,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 13.h),

          // ADDRESS

          _detailRow(

            context,

            Icons.location_on_outlined,

            dealer.address.isEmpty
                ? 'Address not available'
                : dealer.address,
          ),

          SizedBox(height: 9.h),

          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: dealer.mobileNo.isEmpty ? null : onCall,
                  child: _detailRow(
                    context,
                    Icons.phone_outlined,
                    dealer.mobileNo.isEmpty
                        ? 'Phone number not available'
                        : dealer.mobileNo,
                  ),
                ),
              ),
              if (dealer.isOpen != null) ...[
                SizedBox(width: 8.w),
                Icon(
                  Icons.access_time_rounded,
                  size: 17.sp,
                  color: dealer.isOpen! ? Colors.green : Colors.red,
                ),
                SizedBox(width: 4.w),
                Text(
                  dealer.isOpen! ? 'Open Now' : 'Closed',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: dealer.isOpen! ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ],
          ),
          // THIRD-PARTY ATTRIBUTION

          for (final item in dealer.attributions)

            if ((item['provider'] ?? '').isNotEmpty)

              Padding(

                padding: EdgeInsets.only(top: 6.h),

                child: InkWell(

                  onTap: () async {

                    final uri = Uri.tryParse(
                      item['providerUri'] ?? '',
                    );

                    if (uri != null &&
                        uri.scheme == 'https') {

                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },

                  child: Text(

                    item['provider']!,

                    style: TextStyle(

                      fontSize: 10.sp,

                      color: context.appSubText,

                      decoration:
                          TextDecoration.underline,
                    ),
                  ),
                ),
              ),

          SizedBox(height: 12.h),

          Divider(
            color: context.appBorder,
            height: 1,
          ),

          SizedBox(height: 12.h),

          // ACTION BUTTONS

          Row(

            children: [

              Expanded(

                child: OutlinedButton.icon(

                  onPressed: onDirections,

                  icon: Icon(

                    Icons.directions_outlined,

                    size: 17.sp,
                  ),

                  label: Text(

                    'Directions',

                    style: TextStyle(
                      fontSize: 11.sp,
                    ),
                  ),

                  style: OutlinedButton.styleFrom(

                    foregroundColor:
                        context.appPrimary,

                    minimumSize: Size(0, 38.h),

                    padding: EdgeInsets.symmetric(
                      horizontal: 5.w,
                    ),

                    side: BorderSide(
                      color: context.appPrimary,
                    ),

                    shape: RoundedRectangleBorder(

                      borderRadius:
                          BorderRadius.circular(9.r),
                    ),
                  ),
                ),
              ),

              SizedBox(width: 9.w),

              Expanded(

                child: ElevatedButton.icon(

                  onPressed: onSelect,

                  icon: Icon(

                    Icons.check_circle_outline,

                    size: 17.sp,
                  ),

                  label: Text(

                    'Select Dealer',

                    style: TextStyle(

                      fontSize: 11.sp,

                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),

                  style: ElevatedButton.styleFrom(

                    backgroundColor:
                        context.appPrimary,

                    foregroundColor:
                        context.appOnPrimary,

                    minimumSize: Size(0, 38.h),

                    padding: EdgeInsets.symmetric(
                      horizontal: 5.w,
                    ),

                    elevation: 0,

                    shape: RoundedRectangleBorder(

                      borderRadius:
                          BorderRadius.circular(9.r),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String text,
  ) {

    return Row(

      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        Icon(

          icon,

          color: context.appPrimary,

          size: 18.sp,
        ),

        SizedBox(width: 8.w),

        Expanded(

          child: Text(

            text,

            style: TextStyle(

              fontSize: 12.sp,

              color: context.appOnCard,
            ),
          ),
        ),
      ],
    );
  }
}