import 'package:flutter/material.dart';

import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:solufine/core/theme/app_dynamic_colors.dart';

class FutureDealerErrorView extends StatelessWidget {

  final String message;

  final VoidCallback onRetry;

  const FutureDealerErrorView({
    super.key,

    required this.message,

    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {

    return Center(

      child: SingleChildScrollView(

        padding: EdgeInsets.all(24.w),

        child: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            Icon(

              Icons.error_outline_rounded,

              size: 55.sp,

              color: Colors.red,
            ),

            SizedBox(height: 12.h),

            Text(

              'Something went wrong',

              style: TextStyle(

                fontSize: 15.sp,

                fontWeight: FontWeight.w700,

                color: context.appOnCard,
              ),
            ),

            SizedBox(height: 8.h),

            Text(

              message,

              textAlign: TextAlign.center,

              style: TextStyle(

                color: context.appSubText,

                fontSize: 12.sp,
              ),
            ),

            SizedBox(height: 14.h),

            OutlinedButton.icon(

              onPressed: onRetry,

              icon: const Icon(
                Icons.refresh_rounded,
              ),

              label: const Text('Retry'),

              style: OutlinedButton.styleFrom(

                foregroundColor:
                    context.appPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}