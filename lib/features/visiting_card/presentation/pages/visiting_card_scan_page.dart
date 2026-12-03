import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:image_picker/image_picker.dart';

import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';

import 'package:solufine/core/utility/cameracapturepage.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/utility/widgets/custom_button.dart';
import 'package:solufine/core/utility/widgets/custom_textformfield.dart';

import '../../domain/entities/visiting_card_entity.dart';
import '../bloc/visiting_card_bloc.dart';
import '../bloc/visiting_card_event.dart';
import '../bloc/visiting_card_state.dart';

class VisitingCardScanPage extends StatefulWidget {
  const VisitingCardScanPage({super.key});

  @override
  State<VisitingCardScanPage> createState() =>
      _VisitingCardScanPageState();
}

class _VisitingCardScanPageState
    extends State<VisitingCardScanPage> {

  final _picker = ImagePicker();
  final _formKey = GlobalKey<FormState>();

  final _shopController = TextEditingController();
  final _ownerController = TextEditingController();
  final _mobileController = TextEditingController();
  final _alternateController = TextEditingController();
  final _gstController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isPicking = false;

  @override
  void dispose() {
    _shopController.dispose();
    _ownerController.dispose();
    _mobileController.dispose();
    _alternateController.dispose();
    _gstController.dispose();
    _emailController.dispose();
    _addressController.dispose();

    super.dispose();
  }

  // ===========================================
  // CAPTURE OR PICK IMAGE
  // ===========================================

  Future<void> _selectImage({
    required bool fromCamera,
  }) async {

    if (_isPicking) return;

    final bloc = context.read<VisitingCardBloc>();

    if (bloc.state.status ==
        VisitingCardStatus.loading) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _isPicking = true);

    try {

      String? path;

      if (fromCamera) {

        path = await Navigator.of(context).push<String>(
          MaterialPageRoute(
            builder: (_) => const CameraCapturePage(),
          ),
        );

      } else {

        final image = await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 95,
        );

        path = image?.path;
      }

      if (!mounted ||
          path == null ||
          path.trim().isEmpty) {
        return;
      }

      bloc.add(
        ScanVisitingCardEvent(path),
      );

    } catch (e) {

      if (!mounted) return;

      _showMessage(
        'Unable to select visiting card image.',
      );

    } finally {

      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  // ===========================================
  // POPULATE REVIEW FORM
  // ===========================================

  void _fillControllers(VisitingCardEntity card) {

    _shopController.text = card.shopName;
    _ownerController.text = card.ownerName;
    _mobileController.text = card.mobileNo;
    _alternateController.text = card.alternateMobileNo;
    _gstController.text = card.gstNo;
    _emailController.text = card.email;
    _addressController.text = card.address;
  }

  void _showMessage(String message) {

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTextStyles.body,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ===========================================
  // RETURN EDITED DATA TO DEALER FORM
  // ===========================================

  void _applyDetails(VisitingCardEntity card) {

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final result = VisitingCardEntity(
      shopName: _shopController.text.trim(),
      ownerName: _ownerController.text.trim(),
      mobileNo: _mobileController.text.trim(),
      alternateMobileNo:
          _alternateController.text.trim(),
      gstNo: _gstController.text.trim().toUpperCase(),
      email: _emailController.text.trim(),
      address: _addressController.text.trim(),
      rawText: card.rawText,
      website: card.website,
      designation: card.designation,
    );

    Navigator.pop(context, result);
  }

  // ===========================================
  // BUILD PAGE
  // ===========================================

  @override
  Widget build(BuildContext context) {

    return BlocConsumer<
        VisitingCardBloc,
        VisitingCardState>(

      listener: (context, state) {

        if (state.status ==
                VisitingCardStatus.success &&
            state.card != null) {

          _fillControllers(state.card!);
        }

        if (state.status ==
            VisitingCardStatus.failure) {

          _showMessage(state.errorMessage);
        }
      },

      builder: (context, state) {

        final isLoading =
            state.status == VisitingCardStatus.loading;

        final hasResult =
            state.status == VisitingCardStatus.success &&
            state.card != null;

        return Scaffold(

          backgroundColor: context.backgroundColor,

          appBar: CustomAppBar(
            title: 'Scan Visiting Card',
            showBackButton: true,
            onBackTap: () => Navigator.pop(context),
          ),

          bottomNavigationBar: hasResult
              ? SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(16.w),

                    child: CustomButton(
                      text: 'Apply to Dealer Form',

                      onPressed: () {
                        _applyDetails(state.card!);
                      },

                      isLoading: false,

                      backgroundColor:
                          context.primaryColor,

                      textColor:
                          context.onPrimaryColor,
                    ),
                  ),
                )
              : null,

          body: SafeArea(

            child: SingleChildScrollView(

              padding: EdgeInsets.all(16.w),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [

                 // _buildHeader(),

                  SizedBox(height: 20.h),

                  _buildImagePreview(
                    state.imagePath,
                    isLoading,
                  ),

                  SizedBox(height: 16.h),

                  _buildCaptureButtons(
                    isLoading || _isPicking,
                  ),

                  if (isLoading) ...[

                    SizedBox(height: 20.h),

                    _buildProcessingCard(),
                  ],

                  if (state.status ==
                      VisitingCardStatus.failure) ...[

                    SizedBox(height: 16.h),

                    _buildErrorCard(
                      state.errorMessage,
                    ),
                  ],

                  if (hasResult) ...[

                    SizedBox(height: 20.h),

                    _buildSuccessCard(),

                    SizedBox(height: 20.h),

                    _buildReviewForm(),

                    SizedBox(height: 12.h),

                    _buildRawTextCard(
                      state.card!.rawText,
                    ),
                  ],

                  if (!hasResult && !isLoading) ...[

                    SizedBox(height: 20.h),

                    _buildTipsCard(),
                  ],

                  SizedBox(height: 20.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ===========================================
  // HEADER
  // ===========================================

  Widget _buildHeader() {

    return Container(

      width: double.infinity,

      padding: EdgeInsets.all(20.w),

      decoration: BoxDecoration(

        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,

          colors: [
            context.appPrimary,
            Color.lerp(
              context.appPrimary,
              Colors.black,
              0.25,
            )!,
          ],
        ),

        borderRadius: BorderRadius.circular(22.r),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10.w,
              vertical: 6.h,
            ),

            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.15,
              ),

              borderRadius:
                  BorderRadius.circular(30.r),
            ),

            child: Row(
              mainAxisSize: MainAxisSize.min,

              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 15.sp,
                ),

                SizedBox(width: 6.w),

                Text(
                  'SMART SCANNER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 16.h),

          Text(
            'Scan. Review.\nRegister.',
            style: TextStyle(
              fontSize: 27.sp,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.2,
            ),
          ),

          SizedBox(height: 10.h),

          Text(
            'Automatically fill dealer information '
            'from a visiting card.',
            style: TextStyle(
              color: Colors.white.withValues(
                alpha: 0.85,
              ),
              fontSize: 13.sp,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // IMAGE PREVIEW
  // ===========================================

  Widget _buildImagePreview(
    String imagePath,
    bool isLoading,
  ) {

    return Container(

      height: 210.h,
      width: double.infinity,

      decoration: BoxDecoration(
        color: context.appInputBackground,

        borderRadius:
            BorderRadius.circular(20.r),

        border: Border.all(
          color: context.appBorder,
        ),
      ),

      child: ClipRRect(
        borderRadius:
            BorderRadius.circular(20.r),

        child: Stack(
          fit: StackFit.expand,

          children: [

            if (imagePath.isNotEmpty)

              Image.file(
                File(imagePath),
                fit: BoxFit.contain,

                errorBuilder: (_, __, ___) {
                  return const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                    ),
                  );
                },
              )

            else

              Center(

                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,

                  children: [

                    Container(

                      width: 76.w,
                      height: 76.w,

                      decoration: BoxDecoration(
                        color: context.appPrimary
                            .withValues(alpha: 0.10),

                        borderRadius:
                            BorderRadius.circular(22.r),
                      ),

                      child: Icon(
                        Icons.document_scanner_outlined,
                        color: context.appPrimary,
                        size: 38.sp,
                      ),
                    ),

                    SizedBox(height: 15.h),

                    Text(
                      'Position your visiting card',
                      style: AppTextStyles.cardTitle,
                    ),

                    SizedBox(height: 5.h),

                    Text(
                      'Keep all card details visible',
                      style: AppTextStyles.bodySmall
                          .copyWith(
                        color: context.appSubText,
                      ),
                    ),
                  ],
                ),
              ),

            // Corner scanner frame.

            Positioned.fill(
              child: IgnorePointer(
                child: Padding(
                  padding: EdgeInsets.all(12.w),

                  child: CustomPaint(
                    painter: _CardFramePainter(
                      color: context.appPrimary,
                    ),
                  ),
                ),
              ),
            ),

            if (isLoading)

              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(
                    alpha: 0.28,
                  ),

                  child: const _ScanningAnimation(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ===========================================
  // CAMERA AND GALLERY BUTTONS
  // ===========================================

  Widget _buildCaptureButtons(bool disabled) {

    return Row(

      children: [

        Expanded(
          child: FilledButton.icon(

            onPressed: disabled
                ? null
                : () => _selectImage(
                    fromCamera: true,
                  ),

            icon: const Icon(
              Icons.camera_alt_outlined,
            ),

            label: const Text('Camera'),

            style: FilledButton.styleFrom(
              backgroundColor:
                  context.appPrimary,

              foregroundColor:
                  context.onPrimaryColor,

              minimumSize: Size(0, 48.h),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(13.r),
              ),
            ),
          ),
        ),

        SizedBox(width: 12.w),

        Expanded(
          child: OutlinedButton.icon(

            onPressed: disabled
                ? null
                : () => _selectImage(
                    fromCamera: false,
                  ),

            icon: const Icon(
              Icons.photo_library_outlined,
            ),

            label: const Text('Gallery'),

            style: OutlinedButton.styleFrom(

              foregroundColor:
                  context.appPrimary,

              minimumSize: Size(0, 48.h),

              side: BorderSide(
                color: context.appPrimary,
              ),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(13.r),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================
  // PROCESSING CARD
  // ===========================================

  Widget _buildProcessingCard() {

    return Container(

      padding: EdgeInsets.all(16.w),

      decoration: BoxDecoration(
        color: context.appPrimary.withValues(
          alpha: 0.07,
        ),

        borderRadius:
            BorderRadius.circular(16.r),

        border: Border.all(
          color: context.appPrimary.withValues(
            alpha: 0.20,
          ),
        ),
      ),

      child: Column(

        children: [

          Row(

            children: [

              SizedBox(
                width: 30.w,
                height: 30.w,

                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: context.appPrimary,
                ),
              ),

              SizedBox(width: 14.w),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      'Reading visiting card...',
                      style: AppTextStyles.cardTitle,
                    ),

                    SizedBox(height: 4.h),

                    Text(
                      'Extracting shop and contact details',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 16.h),

          ClipRRect(
            borderRadius:
                BorderRadius.circular(20.r),

            child: LinearProgressIndicator(
              minHeight: 5.h,
              color: context.appPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // SUCCESS CARD
  // ===========================================

  Widget _buildSuccessCard() {

    return Container(

      padding: EdgeInsets.all(14.w),

      decoration: BoxDecoration(
        color: context.appPrimary.withValues(
          alpha: 0.08,
        ),

        borderRadius:
            BorderRadius.circular(16.r),

        border: Border.all(
          color: context.appPrimary.withValues(
            alpha: 0.25,
          ),
        ),
      ),

      child: Row(

        children: [

          CircleAvatar(
            radius: 21.r,

            backgroundColor:
                context.appPrimary.withValues(
              alpha: 0.12,
            ),

            child: Icon(
              Icons.check_circle_outline_rounded,
              color: context.appPrimary,
              size: 26.sp,
            ),
          ),

          SizedBox(width: 12.w),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  'Scan completed',
                  style: AppTextStyles.cardTitle
                      .copyWith(
                    color: context.appPrimary,
                  ),
                ),

                SizedBox(height: 4.h),

                Text(
                  'Review the extracted details '
                  'before applying.',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // REVIEW FORM
  // ===========================================

  Widget _buildReviewForm() {

    return Form(
      key: _formKey,

      child: Container(

        width: double.infinity,

        padding: EdgeInsets.all(16.w),

        decoration: BoxDecoration(
          color: context.appCard,

          borderRadius:
              BorderRadius.circular(20.r),

          border: Border.all(
            color: context.appBorder,
          ),
        ),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,


          // children: [

          //   Row(
          //     children: [

          //       Icon(
          //         Icons.contact_page_outlined,
          //         color: context.appPrimary,
          //       ),

          //       SizedBox(width: 8.w),

          //       Expanded(
          //         child: Text(
          //           'Extracted Information',
          //           style: AppTextStyles.cardTitle,
          //         ),
          //       ),
          //     ],
          //   ),

          //   SizedBox(height: 6.h),

          //   Text(
          //     'You can edit any incorrect information.',
          //     style: AppTextStyles.bodySmall.copyWith(
          //       color: context.appSubText,
          //     ),
          //   ),

          //   SizedBox(height: 20.h),

          //   _buildField(
          //     controller: _shopController,
          //     label: 'Shop Name',
          //     icon: Icons.storefront_outlined,
          //   ),

          //   _buildField(
          //     controller: _ownerController,
          //     label: 'Owner Name',
          //     icon: Icons.person_outline,
          //   ),

          //   _buildField(
          //     controller: _mobileController,
          //     label: 'Mobile Number',
          //     icon: Icons.phone_outlined,
          //     maxLength: 10,
          //     keyboardType: TextInputType.phone,
          //     validator: _validateMobile,
          //   ),

          //   _buildField(
          //     controller: _alternateController,
          //     label: 'Alternate Mobile Number',
          //     icon: Icons.phone_in_talk_outlined,
          //     maxLength: 10,
          //     keyboardType: TextInputType.phone,
          //     validator: _validateMobile,
          //   ),

          //   _buildField(
          //     controller: _gstController,
          //     label: 'GST Number',
          //     icon: Icons.receipt_long_outlined,
          //     maxLength: 15,

          //     validator: (value) {

          //       final gst =
          //           value?.trim().toUpperCase() ?? '';

          //       if (gst.isEmpty) return null;

          //       if (!RegExp(
          //         r'^[0-9]{2}[A-Z]{5}[0-9]{4}'
          //         r'[A-Z][1-9A-Z]Z[0-9A-Z]$',
          //       ).hasMatch(gst)) {

          //         return 'Enter valid GST number';
          //       }

          //       return null;
          //     },
          //   ),

          //   _buildField(
          //     controller: _emailController,
          //     label: 'Email Address',
          //     icon: Icons.mail_outline,
          //     keyboardType:
          //         TextInputType.emailAddress,

          //     validator: (value) {

          //       final email = value?.trim() ?? '';

          //       if (email.isEmpty) return null;

          //       if (!RegExp(
          //         r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
          //       ).hasMatch(email)) {

          //         return 'Enter valid email address';
          //       }

          //       return null;
          //     },
          //   ),

          //   _buildField(
          //     controller: _addressController,
          //     label: 'Business Address',
          //     icon: Icons.location_on_outlined,
          //     maxLines: 3,
          //   ),
          // ],




        ),
        
      ),






    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {

    return Padding(

      padding: EdgeInsets.only(bottom: 12.h),

      child: CustomTextFormField(
        controller: controller,
        hintText: label,
        labelText: label,
        prefixIcon: icon,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        validator: validator,
      ),
    );
  }

  String? _validateMobile(String? value) {

    final mobile = value?.trim() ?? '';

    if (mobile.isEmpty) return null;

    if (!RegExp(r'^\d{10}$').hasMatch(mobile)) {
      return 'Enter valid 10 digit mobile number';
    }

    return null;
  }

  // ===========================================
  // SHOW ORIGINAL OCR TEXT
  // ===========================================

  Widget _buildRawTextCard(String rawText) {

    return Container(

      decoration: BoxDecoration(
        color: context.appCard,

        borderRadius:
            BorderRadius.circular(15.r),

        border: Border.all(
          color: context.appBorder,
        ),
      ),

      child: ExpansionTile(

        leading: Icon(
          Icons.subject_rounded,
          color: context.appPrimary,
        ),

        title: Text(
          'View scanned text',
          style: AppTextStyles.body,
        ),

        childrenPadding: EdgeInsets.all(16.w),

        children: [

          Align(
            alignment: Alignment.centerLeft,

            child: SelectableText(
              rawText,
              style: AppTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================
  // SCANNING TIPS
  // ===========================================

  Widget _buildTipsCard() {

    return Container(

      padding: EdgeInsets.all(16.w),

      decoration: BoxDecoration(
        color: context.appCard,

        borderRadius:
            BorderRadius.circular(16.r),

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
                Icons.lightbulb_outline_rounded,
                color: context.appPrimary,
              ),

              SizedBox(width: 8.w),

              Text(
                'Tips for better results',
                style: AppTextStyles.cardTitle,
              ),
            ],
          ),

          SizedBox(height: 14.h),

          _buildTip(
            Icons.light_mode_outlined,
            'Use good lighting and avoid reflections.',
          ),

          _buildTip(
            Icons.crop_free_rounded,
            'Keep the entire card inside the image.',
          ),

          _buildTip(
            Icons.center_focus_strong_outlined,
            'Make sure the text is clear and focused.',
          ),
        ],
      ),
    );
  }

  Widget _buildTip(
    IconData icon,
    String text,
  ) {

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),

      child: Row(
        children: [

          Icon(
            icon,
            size: 18.sp,
            color: context.appPrimary,
          ),

          SizedBox(width: 10.w),

          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String message) {

    return Container(

      width: double.infinity,

      padding: EdgeInsets.all(14.w),

      decoration: BoxDecoration(
        color: context.appColors.error.withValues(
          alpha: 0.08,
        ),

        borderRadius:
            BorderRadius.circular(12.r),
      ),

      child: Text(
        message,
        style: AppTextStyles.body.copyWith(
          color: context.appColors.error,
        ),
      ),
    );
  }
}

// ===============================================
// CARD FRAME CORNERS
// ===============================================

class _CardFramePainter extends CustomPainter {

  final Color color;

  _CardFramePainter({
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {

    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const length = 25.0;

    final w = size.width;
    final h = size.height;

    final path = Path()

      // TOP LEFT
      ..moveTo(0, length)
      ..lineTo(0, 0)
      ..lineTo(length, 0)

      // TOP RIGHT
      ..moveTo(w - length, 0)
      ..lineTo(w, 0)
      ..lineTo(w, length)

      // BOTTOM LEFT
      ..moveTo(0, h - length)
      ..lineTo(0, h)
      ..lineTo(length, h)

      // BOTTOM RIGHT
      ..moveTo(w - length, h)
      ..lineTo(w, h)
      ..lineTo(w, h - length);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
    covariant _CardFramePainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}

// ===============================================
// ANIMATED SCANNING LINE
// ===============================================

class _ScanningAnimation extends StatefulWidget {
  const _ScanningAnimation();

  @override
  State<_ScanningAnimation> createState() =>
      _ScanningAnimationState();
}

class _ScanningAnimationState
    extends State<_ScanningAnimation>
    with SingleTickerProviderStateMixin {

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return AnimatedBuilder(

      animation: _controller,

      builder: (context, child) {

        return LayoutBuilder(

          builder: (context, constraints) {

            return Stack(

              children: [

                Positioned(

                  top: 10 +
                      _controller.value *
                      (constraints.maxHeight - 22)
                          .clamp(0.0, double.infinity)
                          .toDouble(),

                  left: 10,
                  right: 10,

                  child: Container(

                    height: 3,

                    decoration: BoxDecoration(

                      gradient: const LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.greenAccent,
                          Colors.transparent,
                        ],
                      ),

                      boxShadow: [
                        BoxShadow(
                          color: Colors.greenAccent
                              .withValues(alpha: 0.8),
                          blurRadius: 14,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}