import 'package:flutter/material.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';

class NearbyDealerDialog extends StatelessWidget {
  final int dealerCount;
  final Future<void> Function() onAskLater;

  const NearbyDealerDialog({
    super.key,
    required this.dealerCount,
    required this.onAskLater,
  });

  // ==========================================================
  // SHOW DIALOG
  // ==========================================================

  static Future<bool> show({
    required BuildContext context,
    required int dealerCount,
    required Future<void> Function() onAskLater,
  }) async {
    if (dealerCount <= 0 || !context.mounted) {
      return false;
    }

    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: context.appColors.scrim.withValues(alpha: 0.54),
      barrierLabel: 'Nearby Dealers',
      transitionDuration: const Duration(milliseconds: 280),

      pageBuilder: (context, animation, secondaryAnimation) {
        return NearbyDealerDialog(
          dealerCount: dealerCount,
          onAskLater: onAskLater,
        );
      },

      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );

        return FadeTransition(
          opacity: curvedAnimation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: 0.92,
              end: 1.0,
            ).animate(curvedAnimation),
            child: child,
          ),
        );
      },
    );

    return result ?? false;
  }

  // ==========================================================
  // MAIN DIALOG
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.cardBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,

      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),

      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              _buildHeader(context),
              const SizedBox(height: 16),
              _buildDealerCountCard(context),
              const SizedBox(height: 12),
              Text(
                'Explore registered dealers around '
                'your current location.',
                style: AppTextStyles.dialogBody.copyWith(
                  color: context.secondaryTextColor,
                ),
              ),

              const SizedBox(height: 18),

              _buildActionButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // COMPACT HEADER
  // ==========================================================

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,

      children: [
        Container(
          height: 52,
          width: 52,

          decoration: BoxDecoration(
            color: context.primaryColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),

          child: Icon(
            Icons.storefront_rounded,
            color: context.primaryColor,
            size: 29,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                dealerCount == 1 ? 'Nearby Dealer' : 'Nearby Dealers',

                style: AppTextStyles.dialogTitle.copyWith(
                  color: context.cardTextColor,
                ),
              ),

              const SizedBox(height: 5),

              Row(
                children: [
                  Container(
                    height: 7,
                    width: 7,

                    decoration: BoxDecoration(
                      color: context.primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),

                  const SizedBox(width: 6),

                  Expanded(
                    child: Text(
                      'Available near you',
                      style: AppTextStyles.caption.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(width: 4),

        // CLOSE BUTTON
        IconButton(
          tooltip: 'Close',

          onPressed: () {
            Navigator.of(context).pop(false);
          },

          style: IconButton.styleFrom(
            backgroundColor: context.appTheme.inputBackground,
            foregroundColor: context.secondaryTextColor,
          ),

          icon: const Icon(Icons.close_rounded, size: 19),
        ),
      ],
    );
  }

  // ==========================================================
  // DEALER COUNT CARD
  // ==========================================================

  Widget _buildDealerCountCard(BuildContext context) {
    final count = dealerCount.toString().padLeft(2, '0');

    final dealerLabel = dealerCount == 1
        ? 'Registered dealer'
        : 'Registered dealers';

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

      decoration: BoxDecoration(
        color: context.primaryColor.withValues(alpha: 0.06),

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: context.borderColor),
      ),

      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'DEALERS FOUND',

                  style: AppTextStyles.badge.copyWith(
                    color: context.primaryColor,
                  ),
                ),

                const SizedBox(height: 5),

                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,

                  children: [
                    Text(
                      count,

                      style: AppTextStyles.displayLarge.copyWith(
                        color: context.cardTextColor,
                      ),
                    ),

                    Text(
                      dealerLabel,

                      style: AppTextStyles.caption.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          _buildLocationIcon(context),
        ],
      ),
    );
  }

  // ==========================================================
  // MODERN LOCATION RADAR ICON
  // ==========================================================

  Widget _buildLocationIcon(BuildContext context) {
    return SizedBox(
      height: 68,
      width: 68,

      child: Stack(
        alignment: Alignment.center,

        children: [
          Container(
            height: 68,
            width: 68,

            decoration: BoxDecoration(
              color: context.primaryColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
          ),

          Container(
            height: 50,
            width: 50,

            decoration: BoxDecoration(
              shape: BoxShape.circle,

              border: Border.all(
                color: context.primaryColor.withValues(alpha: 0.3),
                width: 1.2,
              ),
            ),
          ),

          Container(
            height: 34,
            width: 34,

            decoration: BoxDecoration(
              color: context.primaryColor.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
          ),

          Icon(
            Icons.location_on_rounded,
            color: context.primaryColor,
            size: 31,
          ),

          Positioned(top: 14, left: 9, child: _buildRadarDot(context)),

          Positioned(right: 8, bottom: 17, child: _buildRadarDot(context)),

          Positioned(left: 22, bottom: 6, child: _buildRadarDot(context)),
        ],
      ),
    );
  }

  Widget _buildRadarDot(BuildContext context) {
    return Container(
      height: 6,
      width: 6,

      decoration: BoxDecoration(
        color: context.primaryColor.withValues(alpha: 0.7),
        shape: BoxShape.circle,
      ),
    );
  }

  // ==========================================================
  // COMPACT ACTION BUTTONS
  // ==========================================================

  Widget _buildActionButtons(BuildContext context) {
    var saving = false;
    var failed = false;
    return StatefulBuilder(
      builder: (context, update) {
        return AbsorbPointer(
          absorbing: saving,
          child: _actions(context, failed, () async {
            update(() => saving = true);
            try {
              await onAskLater();
              if (context.mounted &&
                  ModalRoute.of(context)?.isCurrent == true) {
                Navigator.of(context).pop(false);
              }
            } catch (error) {
              debugPrint('Ask Later failed: $error');
              if (context.mounted) {
                update(() {
                  saving = false;
                  failed = true;
                });
              }
            }
          }),
        );
      },
    );
  }

  Widget _actions(BuildContext context, bool failed, VoidCallback save) {
    return Row(
      children: [
        // ASK LATER BUTTON
        Expanded(
          flex: 1,

          child: OutlinedButton(
            onPressed: save,

            style: OutlinedButton.styleFrom(
              foregroundColor: context.secondaryTextColor,

              minimumSize: const Size(0, 48),

              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),

              side: BorderSide(color: context.borderColor),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),

            child: Text(
              failed ? 'Retry save' : 'Ask Later',

              style: AppTextStyles.buttonSmall,
            ),
          ),
        ),

        const SizedBox(width: 10),

        // VIEW DEALERS BUTTON
        Expanded(
          flex: 2,

          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),

              color: context.primaryColor,

              boxShadow: [
                BoxShadow(
                  color: context.primaryColor.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),

            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),

              child: InkWell(
                borderRadius: BorderRadius.circular(12),

                onTap: () {
                  Navigator.of(context).pop(true);
                },

                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),

                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),

                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        Flexible(
                          child: Text(
                            'View Dealers',

                            textAlign: TextAlign.center,

                            style: AppTextStyles.button.copyWith(
                              color: context.onPrimaryColor,
                            ),
                          ),
                        ),

                        const SizedBox(width: 7),

                        Icon(
                          Icons.arrow_forward_rounded,
                          color: context.onPrimaryColor,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
