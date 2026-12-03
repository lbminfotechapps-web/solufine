import 'package:flutter/material.dart';

import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:solufine/core/theme/app_dynamic_colors.dart';

class FutureDealerEmptyView extends StatelessWidget {

  final String title;

  final String message;

  final String? buttonText;

  final VoidCallback? onPressed;

  const FutureDealerEmptyView({
    super.key,

    required this.title,

    required this.message,

    this.buttonText,

    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {

    return Center(

      child: SingleChildScrollView(

        padding: EdgeInsets.all(24.w),

        child: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            Container(

              padding: EdgeInsets.all(18.w),

              decoration: BoxDecoration(

                shape: BoxShape.circle,

                color:
                    context.appPrimary.withValues(
                  alpha: 0.07,
                ),
              ),

              child: Icon(

                Icons.store_mall_directory_outlined,

                size: 55.sp,

                color: context.appPrimary,
              ),
            ),

            SizedBox(height: 15.h),

            Text(

              title,

              style: TextStyle(

                fontSize: 16.sp,

                fontWeight: FontWeight.w700,

                color: context.appOnCard,
              ),
            ),

            SizedBox(height: 8.h),

            Text(

              message,

              textAlign: TextAlign.center,

              style: TextStyle(

                fontSize: 12.sp,

                color: context.appSubText,
              ),
            ),

            if (onPressed != null &&
                buttonText != null) ...[

              SizedBox(height: 15.h),

              OutlinedButton.icon(

                onPressed: onPressed,

                icon: const Icon(
                  Icons.search_rounded,
                ),

                label: Text(buttonText!),

                style: OutlinedButton.styleFrom(

                  foregroundColor:
                      context.appPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}