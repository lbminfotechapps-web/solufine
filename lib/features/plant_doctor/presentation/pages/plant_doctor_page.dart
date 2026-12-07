import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/theme/app_theme_context.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/theme/typography/app_text_styles.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';

import '../../domain/entities/plant_analysis_type.dart';
import '../../domain/entities/disease_product_response_entity.dart';
import '../../domain/entities/plant_product_entity.dart';
import '../bloc/plant_doctor_bloc.dart';
import '../bloc/plant_doctor_event.dart';
import '../bloc/plant_doctor_state.dart';

class PlantDoctorPage extends StatelessWidget {
  const PlantDoctorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PlantDoctorView();
  }
}

class _PlantDoctorView extends StatelessWidget {
  const _PlantDoctorView();

  // ==========================================
  // LANGUAGE OPTIONS
  // ==========================================

  static const Map<String, String> languages = {
    'marathi': 'मराठी',
    'hindi': 'हिंदी',
    'english': 'English',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,

      appBar: CustomAppBar(
        backgroundColor: context.primaryColor,

        titleStyle: AppTextStyles.appBarTitle.copyWith(
          color: context.onPrimaryColor,
        ),

        title: 'Plant AI Doctor',

        // showBackButton: true,
      ),

      body: BlocConsumer<PlantDoctorBloc, PlantDoctorState>(
        listenWhen: (previous, current) {
          return previous.selectedType != current.selectedType ||
              previous.langType != current.langType ||
              previous.cropDiseaseResponse != current.cropDiseaseResponse ||
              previous.status != current.status ||
              previous.imagePath != current.imagePath;
        },

        listener: (context, state) {
          // ==============================================
          // AUTOMATIC AI ANALYSIS AFTER IMAGE SELECTION
          // ==============================================

          if (state.status == PlantDoctorStatus.imageSelected &&
              state.imagePath.trim().isNotEmpty) {
            debugPrint('========== PLANT AI ==========');
            debugPrint('Image selected successfully');
            debugPrint('Starting app-side AI analysis');
            debugPrint('==============================');

            _submitAnalysis(context);

            return;
          }

          // ==============================================
          // ERROR MESSAGE
          // ==============================================

          if (state.status == PlantDoctorStatus.failure &&
              state.errorMessage.isNotEmpty) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: context.appColors.error,
                  content: Text(state.errorMessage),
                ),
              );
          }

          // ==============================================
          // SUCCESS
          // ==============================================

          if (state.status == PlantDoctorStatus.success) {
            for (final code
                in state.cropDiseaseResponse?.result?.mappingCodes ??
                    <String>[]) {
              context.read<PlantDoctorBloc>().add(
                GetSuggestedProductsEvent(code),
              );
            }
          }
        },

        builder: (context, state) {
          final disease = state.cropDiseaseResponse?.result;

          final isLoading = state.status == PlantDoctorStatus.loading;

          return Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    // =================================
                    // SCROLLABLE CONTENT
                    // =================================
                    Expanded(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,

                        padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 24.h),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            _buildControls(context, state),
                            SizedBox(height: 10.h),
                            _buildBottomSelector(context, state),
                            SizedBox(height: 10.h),
                            _buildMainArea(context, state),

                            // =================================
                            // NEW API RESULT
                            // =================================
                            if (state.status == PlantDoctorStatus.success &&
                                disease != null) ...[
                              SizedBox(height: 8.h),

                              _buildResultCard(context, state),
                            ],

                            // =================================
                            // RECOMMENDED PRODUCTS
                            // =================================
                            if (state.products.isNotEmpty) ...[
                              SizedBox(height: 14.h),

                              _buildProductsCard(context, state.products),
                            ],

                            if (state.status == PlantDoctorStatus.success &&
                                disease != null)
                              _buildSuggestedProducts(context, state),
                            // =================================
                            // ERROR AND RETRY
                            // =================================
                            if (state.status == PlantDoctorStatus.failure) ...[
                              SizedBox(height: 14.h),

                              _buildErrorCard(context, state),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // =================================
              // LOADING OVERLAY
              // =================================
              // if (isLoading) Positioned.fill(child: _buildLoadingOverlay(context)),
              if (isLoading)
                Positioned.fill(child: _buildLoadingOverlay(context, state)),
            ],
          );
        },
      ),
    );
  }

  // =============================================================
  // LANGUAGE SELECTION
  // =============================================================

  Widget _buildSuggestedProducts(BuildContext context, PlantDoctorState state) {
    final codes =
        state.cropDiseaseResponse?.result?.mappingCodes ?? const <String>[];
    final products = <DiseaseProductEntity>[];
    final seen = <String>{};
    for (final code in codes) {
      final response = state.suggestedProductsByCode[code];
      for (final product
          in response?.result?.products ?? const <DiseaseProductEntity>[]) {
        final key = product.productId.isNotEmpty
            ? product.productId
            : '${product.productName}|${product.packingWithUnit}';
        if (seen.add(key)) products.add(product);
      }
    }
    if (products.isEmpty) return const SizedBox.shrink();
    final language = state.langType;
    return Padding(
      padding: EdgeInsets.only(top: 18.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: context.primaryColor.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(Icons.inventory_2_outlined,
                    color: context.primaryColor, size: 20.sp),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  _localizedText(language, english: 'Suggested products',
                      marathi: 'सुचवलेली उत्पादने', hindi: 'सुझाए गए उत्पाद'),
                  style: AppTextStyles.body.copyWith(
                    fontSize: 16.sp, fontWeight: FontWeight.w700,
                    color: context.cardTextColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          SizedBox(
            height: 180.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: products.length,
              separatorBuilder: (_, _) => SizedBox(width: 12.w),
              itemBuilder: (context, index) {
                final product = products[index];
                final imagePath = product.productImg.trim();
                final placeholder = Center(
                  child: Icon(Icons.spa_outlined,
                      size: 38.sp, color: context.primaryColor.withValues(alpha: .45)),
                );
                return Container(
                  width: 168.w,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: context.cardBackgroundColor,
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 110.h,
                        padding: EdgeInsets.all(12.w),
                        color: context.appTheme.inputBackground,
                        child: imagePath.isEmpty
                            ? placeholder
                            : Image.network(
                                '${ApiClient.imageBaseUrl}products/$imagePath',
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => placeholder,
                                loadingBuilder: (context, child, progress) =>
                                    progress == null ? child : placeholder,
                              ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
                          child: Center(
                            child: Text(
                              product.productName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.body.copyWith(
                                fontSize: 13.sp,
                                height: 1.25,
                                fontWeight: FontWeight.w700,
                                color: context.cardTextColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildControls(BuildContext context, PlantDoctorState state) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: _cardDecoration(context),
      child: Row(
        children: [
          Expanded(child: _buildLanguageDropdown(context, state)),
          IconButton(
            tooltip: 'Gallery',
            icon: Icon(
              Icons.photo_library_outlined,
              color: context.primaryColor,
            ),
            onPressed: () => context.read<PlantDoctorBloc>().add(
              const PickPlantFromGalleryEvent(),
            ),
          ),
          IconButton(
            tooltip: 'Camera',
            icon: Icon(Icons.camera_alt_outlined, color: context.primaryColor),
            onPressed: () => context.read<PlantDoctorBloc>().add(
              const CapturePlantImageEvent(),
            ),
          ),
          IconButton(
            tooltip: 'Share analysis',
            icon: const Icon(Icons.share_outlined),
            color: context.primaryColor,
            onPressed: state.hasResult
                ? () => _shareAnalysis(context, state)
                : null,
          ),
        ],
      ),
    );
  }

  // =============================================================
  // LANGUAGE DROPDOWN
  // =============================================================

  Widget _buildLanguageDropdown(BuildContext context, PlantDoctorState state) {
    final selectedLanguage = languages.containsKey(state.langType)
        ? state.langType
        : 'marathi';

    return Container(
      height: 40.h,

      padding: EdgeInsets.symmetric(horizontal: 10.w),

      decoration: BoxDecoration(
        color: context.appTheme.inputBackground,

        borderRadius: BorderRadius.circular(10.r),

        border: Border.all(color: context.borderColor),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(
            Icons.translate_rounded,
            size: 17.sp,
            color: context.primaryColor,
          ),

          SizedBox(width: 6.w),

          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedLanguage,

              isDense: true,

              dropdownColor: context.cardBackgroundColor,

              borderRadius: BorderRadius.circular(12.r),

              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: context.primaryColor,
                size: 19.sp,
              ),

              style: AppTextStyles.body.copyWith(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: context.primaryColor,
              ),

              items: languages.entries.map((item) {
                return DropdownMenuItem<String>(
                  value: item.key,
                  child: Text(item.value),
                );
              }).toList(),

              onChanged: state.status == PlantDoctorStatus.loading
                  ? null
                  : (value) {
                      if (value == null) return;

                      context.read<PlantDoctorBloc>().add(
                        SelectPlantLanguageEvent(value),
                      );
                    },
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // MAIN IMAGE AREA
  // =============================================================

  Widget _buildMainArea(BuildContext context, PlantDoctorState state) {
    if (state.imagePath.isEmpty) {
      return _buildEmptyState(context);
    }

    return Container(
      width: double.infinity,
      height: 200.h,

      decoration: _cardDecoration(context),

      clipBehavior: Clip.antiAlias,

      child: Stack(
        children: [
          // IMAGE
          Positioned.fill(
            child: Image.file(
              File(state.imagePath),

              fit: BoxFit.cover,

              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: Colors.grey,
                        size: 40.sp,
                      ),

                      SizedBox(height: 8.h),

                      const Text('Unable to load image'),
                    ],
                  ),
                );
              },
            ),
          ),

          // CHANGE IMAGE BUTTON
          Positioned(
            top: 12.h,
            right: 12.w,

            child: Material(
              color: Colors.black.withOpacity(.5),

              shape: const CircleBorder(),

              child: IconButton(
                onPressed: () {
                  context.read<PlantDoctorBloc>().add(
                    const PickPlantFromGalleryEvent(),
                  );
                },

                icon: const Icon(Icons.edit_outlined, color: Colors.white),
              ),
            ),
          ),

          // SELECTED TYPE AND LANGUAGE
          Positioned(
            left: 12.w,
            right: 12.w,
            bottom: 12.h,

            child: Container(
              padding: EdgeInsets.all(12.w),

              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.55),

                borderRadius: BorderRadius.circular(14.r),
              ),

              child: Row(
                children: [
                  Icon(Icons.eco_rounded, color: Colors.white, size: 21.sp),

                  SizedBox(width: 8.w),

                  Expanded(
                    child: Text(
                      state.selectedType.title,

                      style: AppTextStyles.body.copyWith(
                        color: Colors.white,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  Icon(Icons.translate, color: Colors.white, size: 16.sp),

                  SizedBox(width: 6.w),

                  Text(
                    languages[state.langType] ?? 'मराठी',

                    style: AppTextStyles.body.copyWith(
                      color: Colors.white,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // EMPTY IMAGE STATE
  // =============================================================

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 260.h),

      padding: EdgeInsets.all(20.w),

      decoration: BoxDecoration(
        color: context.cardBackgroundColor,

        borderRadius: BorderRadius.circular(22.r),

        border: Border.all(color: context.borderColor),
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          Container(
            width: 76.w,
            height: 76.w,

            decoration: BoxDecoration(
              color: context.appColors.primaryContainer,
              shape: BoxShape.circle,
            ),

            child: Icon(
              Icons.local_florist_rounded,
              size: 38.sp,
              color: context.primaryColor,
            ),
          ),

          SizedBox(height: 14.h),

          Text(
            'Upload Plant Image',

            style: AppTextStyles.body.copyWith(
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
              color: context.primaryColor,
            ),
          ),

          SizedBox(height: 8.h),

          Text(
            'Capture or upload a clear image of the plant '
            'to analyze disease, growth or deficiency.',

            textAlign: TextAlign.center,

            style: AppTextStyles.body.copyWith(
              fontSize: 12.sp,
              color: context.secondaryTextColor,
              height: 1.5,
            ),
          ),

          SizedBox(height: 15.h),

          OutlinedButton.icon(
            onPressed: () {
              context.read<PlantDoctorBloc>().add(
                const PickPlantFromGalleryEvent(),
              );
            },

            icon: Icon(Icons.upload_file_rounded, size: 18.sp),

            label: const Text('Choose image'),

            style: OutlinedButton.styleFrom(
              foregroundColor: context.primaryColor,

              side: BorderSide(color: context.primaryColor),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // CAMERA, GALLERY AND SHARE BUTTONS
  // =============================================================

  // =============================================================
  // BOTTOM ANALYSIS TYPE SELECTOR
  // =============================================================

  Widget _buildBottomSelector(BuildContext context, PlantDoctorState state) {
    return Container(
      height: 48.h,

      padding: EdgeInsets.all(4.w),

      decoration: BoxDecoration(
        color: context.appTheme.inputBackground,

        borderRadius: BorderRadius.circular(30.r),

        border: Border.all(color: context.borderColor),
      ),

      child: Row(
        children: PlantAnalysisType.values.map((type) {
          final isSelected = state.selectedType == type;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                context.read<PlantDoctorBloc>().add(SelectPlantTypeEvent(type));
              },

              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),

                height: double.infinity,

                decoration: BoxDecoration(
                  color: isSelected ? context.primaryColor : Colors.transparent,

                  borderRadius: BorderRadius.circular(26.r),
                ),

                alignment: Alignment.center,

                child: Text(
                  type.title,

                  maxLines: 1,

                  overflow: TextOverflow.ellipsis,

                  style: AppTextStyles.body.copyWith(
                    fontSize: 12.sp,

                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,

                    color: isSelected
                        ? context.onPrimaryColor
                        : context.secondaryTextColor,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // =============================================================
  // ANALYZE BUTTON
  // =============================================================

  // =============================================================
  // SUBMIT ANALYSIS EVENT
  // =============================================================

  // void _submitAnalysis(BuildContext context) {
  //   FocusScope.of(context).unfocus();

  //   final bloc = context.read<PlantDoctorBloc>();

  //   final state = bloc.state;

  //   if (state.status == PlantDoctorStatus.loading) {
  //     return;
  //   }

  //   if (state.imagePath.trim().isEmpty) {
  //     _showMessage(context, 'Please select plant image');

  //     return;
  //   }

  //   if (state.langType.trim().isEmpty) {
  //     _showMessage(context, 'Please select language');

  //     return;
  //   }

  //   // ==========================================
  //   // CALL NEW ANALYSIS EVENT
  //   // ==========================================

  //   bloc.add(
  //     AnalysePlantEvent(
  //       state.imagePath,
  //       state.selectedType,
  //       state.langType,
  //       state.cropName.trim(),
  //     ),
  //   );
  // }

  void _submitAnalysis(BuildContext context) {
    FocusScope.of(context).unfocus();

    final bloc = context.read<PlantDoctorBloc>();
    final state = bloc.state;

    if (state.status == PlantDoctorStatus.loading) {
      debugPrint('AI analysis already running');
      return;
    }

    if (state.imagePath.trim().isEmpty) {
      _showMessage(context, 'Please select plant image');
      return;
    }

    if (state.langType.trim().isEmpty) {
      _showMessage(context, 'Please select language');
      return;
    }

    debugPrint('========== START AI ANALYSIS ==========');
    debugPrint('Crop: ${state.cropName}');
    debugPrint('Language: ${state.langType}');
    debugPrint('Type: ${state.selectedType.name}');
    debugPrint('Calling GetPlantAiConfigEvent');
    debugPrint('=======================================');

    bloc.add(const GetPlantAiConfigEvent());
  }
  // =============================================================
  // NEW STRUCTURED RESULT CARD
  // =============================================================

  Widget _buildResultCard(BuildContext context, PlantDoctorState state) {
    final disease = state.cropDiseaseResponse?.result;

    if (disease == null) {
      return const SizedBox.shrink();
    }

    final severityColor = _getSeverityColor(context, disease.severity);

    final confidence = disease.confidence.clamp(0, 100).toInt();

    final language = disease.language.isNotEmpty
        ? disease.language
        : state.langType;

    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(12.w),

      decoration: _cardDecoration(context),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // ========================================
          // RESULT HEADER
          // ========================================
          Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,

                decoration: BoxDecoration(
                  color: context.appColors.primaryContainer,
                  borderRadius: BorderRadius.circular(13.r),
                ),

                child: Icon(
                  Icons.analytics_outlined,
                  size: 23.sp,
                  color: context.primaryColor,
                ),
              ),

              SizedBox(width: 10.w),

              Expanded(
                child: Text(
                  _localizedText(
                    language,
                    english: 'Analysis Result',
                    marathi: 'विश्लेषण अहवाल',
                    hindi: 'विश्लेषण रिपोर्ट',
                  ),

                  style: AppTextStyles.body.copyWith(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: context.primaryColor,
                  ),
                ),
              ),

              IconButton(
                onPressed: () {
                  _shareAnalysis(context, state);
                },

                icon: Icon(
                  Icons.share_outlined,
                  color: context.primaryColor,
                  size: 22.sp,
                ),
              ),
            ],
          ),

          SizedBox(height: 8.h),

          const Divider(color: Color(0xFFE5EAE4)),

          SizedBox(height: 8.h),

          // ========================================
          // CROP NAME
          // ========================================
          if (disease.cropName.isNotEmpty || state.cropName.isNotEmpty) ...[
            Text(
              _localizedText(
                language,
                english: 'Crop Name',
                marathi: 'पिकाचे नाव',
                hindi: 'फसल का नाम',
              ),

              style: AppTextStyles.body.copyWith(
                fontSize: 11.sp,
                color: context.secondaryTextColor,
              ),
            ),

            SizedBox(height: 5.h),

            Text(
              disease.cropName.isNotEmpty ? disease.cropName : state.cropName,

              style: AppTextStyles.body.copyWith(
                fontSize: 23.sp,
                fontWeight: FontWeight.w800,
                color: context.primaryColor,
              ),
            ),

            SizedBox(height: 8.h),
          ],

          // ========================================
          // DETECTED STATUS
          // ========================================
          if (disease.type.toLowerCase() == 'disease' &&
              disease.assessmentStatus != 'inconclusive')
            _buildDetectionCard(
              context: context,
              detected: disease.detected,
              name: disease.name,
              type: disease.type.isNotEmpty
                  ? disease.type
                  : state.selectedType.name,
              language: language,
            ),

          SizedBox(height: 8.h),

          // ========================================
          // CONFIDENCE
          // ========================================
          if (disease.confidence > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                Text(
                  _localizedText(
                    language,
                    english: 'AI Confidence',
                    marathi: 'AI विश्वास पातळी',
                    hindi: 'AI विश्वास स्तर',
                  ),

                  style: AppTextStyles.body.copyWith(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: context.cardTextColor,
                  ),
                ),

                Text(
                  '$confidence%',

                  style: AppTextStyles.body.copyWith(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    color: context.primaryColor,
                  ),
                ),
              ],
            ),

          SizedBox(height: 8.h),

          if (disease.confidence > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),

              child: LinearProgressIndicator(
                minHeight: 9.h,

                value: confidence / 100,

                color: context.primaryColor,

                backgroundColor: context.appTheme.inputBackground,
              ),
            ),

          SizedBox(height: 8.h),

          // ========================================
          // SEVERITY
          // ========================================
          if (disease.severity.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                Text(
                  _localizedText(
                    language,
                    english: 'Severity',
                    marathi: 'तीव्रता',
                    hindi: 'गंभीरता',
                  ),

                  style: AppTextStyles.body.copyWith(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: context.cardTextColor,
                  ),
                ),

                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 7.h,
                  ),

                  decoration: BoxDecoration(
                    color: severityColor.withOpacity(.12),

                    borderRadius: BorderRadius.circular(20.r),
                  ),

                  child: Text(
                    _severityLabel(disease.severity, language),

                    style: AppTextStyles.body.copyWith(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: severityColor,
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 8.h),
          ],

          const Divider(color: Color(0xFFE5EAE4)),

          // ========================================
          // DESCRIPTION
          // ========================================
          if (disease.description.isNotEmpty)
            _buildDescriptionSection(
              context: context,
              title: _localizedText(
                language,
                english: 'Description',
                marathi: 'वर्णन',
                hindi: 'विवरण',
              ),

              description: disease.description,

              icon: Icons.description_outlined,

              color: context.primaryColor,
            ),

          // ========================================
          // SYMPTOMS
          // ========================================
          if (disease.symptoms.isNotEmpty &&
              disease.type.toLowerCase() == 'growth')
            Table(
              border: TableBorder.all(color: context.primaryColor),
              children: [
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        _localizedText(
                          language,
                          english: 'Growth nutrients',
                          marathi: 'वाढीसाठी पोषक घटक',
                          hindi: 'वृद्धि के लिए पोषक तत्व',
                        ),
                      ),
                    ),
                  ],
                ),
                for (final nutrient in disease.symptoms)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(nutrient),
                      ),
                    ],
                  ),
              ],
            ),
          if (disease.symptoms.isNotEmpty &&
              disease.type.toLowerCase() != 'growth')
            _buildListSection(
              context: context,
              title: _localizedText(
                language,
                english: disease.type.toLowerCase() == 'growth'
                    ? 'Growth nutrients'
                    : 'Possible nutrient deficiencies',
                marathi: disease.type.toLowerCase() == 'growth'
                    ? 'वाढीसाठी पोषक घटक'
                    : 'संभाव्य पोषक घटकांची कमतरता',
                hindi: disease.type.toLowerCase() == 'growth'
                    ? 'वृद्धि के लिए पोषक तत्व'
                    : 'संभावित पोषक तत्वों की कमी',
              ),

              items: disease.symptoms,

              icon: Icons.warning_amber_rounded,

              color: context.appWarning,
            ),

          // ========================================
          // SOLUTION
          // ========================================
          if (disease.solution.isNotEmpty)
            _buildListSection(
              context: context,
              title: _localizedText(
                language,
                english: 'Treatments',
                marathi: 'उपाययोजना',
                hindi: 'उपचार',
              ),

              items: disease.solution,

              icon: Icons.healing_outlined,

              color: context.appSuccess,
            ),

          // ========================================
          // PREVENTION
          // ========================================
          if (disease.prevention.isNotEmpty)
            _buildListSection(
              context: context,
              title: _localizedText(
                language,
                english: 'Prevention',
                marathi: 'प्रतिबंधात्मक उपाय',
                hindi: 'रोकथाम',
              ),

              items: disease.prevention,

              icon: Icons.shield_outlined,

              color: context.primaryColor,
            ),

          SizedBox(height: 8.h),

          // ========================================
          // AI DISCLAIMER
          // ========================================
          _buildDisclaimer(context, language),

          SizedBox(height: 8.h),

          // ========================================
          // SHARE COMPLETE RESULT
          // ========================================
          SizedBox(
            width: double.infinity,

            child: OutlinedButton.icon(
              onPressed: () {
                _shareAnalysis(context, state);
              },

              icon: Icon(Icons.share_rounded, size: 18.sp),

              label: Text(
                _localizedText(
                  language,
                  english: 'Share Analysis',
                  marathi: 'अहवाल शेअर करा',
                  hindi: 'रिपोर्ट शेयर करें',
                ),
              ),

              style: OutlinedButton.styleFrom(
                foregroundColor: context.primaryColor,

                side: BorderSide(color: context.primaryColor),

                padding: EdgeInsets.symmetric(vertical: 12.h),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // DISEASE / ANALYSIS DETECTED CARD
  // =============================================================

  Widget _buildDetectionCard({
    required BuildContext context,
    required bool detected,
    required String name,
    required String type,
    required String language,
  }) {
    final isDisease = type.toLowerCase() == 'disease';

    final color = detected && isDisease
        ? context.appError
        : context.primaryColor;

    final title = isDisease
        ? detected
              ? _localizedText(
                  language,
                  english: 'Possible Disease',
                  marathi: 'संभाव्य रोग',
                  hindi: 'संभावित रोग',
                )
              : _localizedText(
                  language,
                  english: 'No Visible Disease',
                  marathi: 'रोग आढळला नाही',
                  hindi: 'रोग नहीं पाया गया',
                )
        : _localizedText(
            language,
            english: 'Analysis Finding',
            marathi: 'विश्लेषण निष्कर्ष',
            hindi: 'विश्लेषण निष्कर्ष',
          );

    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(10.w),

      decoration: BoxDecoration(
        color: color.withOpacity(.07),

        borderRadius: BorderRadius.circular(14.r),

        border: Border.all(color: color.withOpacity(.20)),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            detected && isDisease
                ? Icons.warning_amber_rounded
                : Icons.eco_outlined,

            color: color,
            size: 24.sp,
          ),

          SizedBox(width: 10.w),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: AppTextStyles.body.copyWith(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),

                if (name.trim().isNotEmpty) ...[
                  SizedBox(height: 5.h),

                  Text(
                    name,

                    style: AppTextStyles.body.copyWith(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: color,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // DESCRIPTION SECTION
  // =============================================================

  Widget _buildDescriptionSection({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
  }) {
    return Padding(
      padding: EdgeInsets.only(top: 10.h),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          _buildSectionHeader(title: title, icon: icon, color: color),

          SizedBox(height: 8.h),

          Text(
            description,

            style: AppTextStyles.body.copyWith(
              fontSize: 12.sp,
              color: context.cardTextColor,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // SYMPTOMS, SOLUTION AND PREVENTION SECTIONS
  // =============================================================

  Widget _buildListSection({
    required BuildContext context,
    required String title,
    required List<String> items,
    required IconData icon,
    required Color color,
  }) {
    return Padding(
      padding: EdgeInsets.only(top: 10.h),

      child: Container(
        width: double.infinity,

        padding: EdgeInsets.all(12.w),

        decoration: BoxDecoration(
          color: color.withOpacity(.045),

          borderRadius: BorderRadius.circular(15.r),

          border: Border.all(color: color.withOpacity(.16)),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            _buildSectionHeader(title: title, icon: icon, color: color),

            SizedBox(height: 8.h),

            ...List.generate(items.length, (index) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == items.length - 1 ? 0 : 6.h,
                ),

                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Container(
                      width: 22.w,
                      height: 22.w,

                      alignment: Alignment.center,

                      decoration: BoxDecoration(
                        color: color.withOpacity(.12),

                        shape: BoxShape.circle,
                      ),

                      child: Text(
                        '${index + 1}',

                        style: AppTextStyles.body.copyWith(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),

                    SizedBox(width: 9.w),

                    Expanded(
                      child: Text(
                        items[index],

                        style: AppTextStyles.body.copyWith(
                          fontSize: 12.sp,
                          color: context.cardTextColor,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // =============================================================
  // COMMON SECTION HEADER
  // =============================================================

  Widget _buildSectionHeader({
    required String title,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 32.w,
          height: 32.w,

          decoration: BoxDecoration(
            color: color.withOpacity(.12),

            borderRadius: BorderRadius.circular(9.r),
          ),

          child: Icon(icon, color: color, size: 18.sp),
        ),

        SizedBox(width: 9.w),

        Expanded(
          child: Text(
            title,

            style: AppTextStyles.body.copyWith(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  // =============================================================
  // SEVERITY COLOR
  // =============================================================

  Color _getSeverityColor(BuildContext context, String severity) {
    switch (severity.trim().toLowerCase()) {
      case 'low':
      case 'mild':
        return context.appSuccess;

      case 'medium':
      case 'moderate':
        return context.appWarning;

      case 'high':
      case 'severe':
        return context.appError;

      case 'critical':
        return context.appError;

      default:
        return context.secondaryTextColor;
    }
  }

  String _severityLabel(String severity, String language) {
    switch (severity.trim().toLowerCase()) {
      case 'low':
      case 'mild':
        return _localizedText(
          language,
          english: 'Low',
          marathi: 'कमी',
          hindi: 'कम',
        );

      case 'medium':
      case 'moderate':
        return _localizedText(
          language,
          english: 'Medium',
          marathi: 'मध्यम',
          hindi: 'मध्यम',
        );

      case 'high':
      case 'severe':
        return _localizedText(
          language,
          english: 'High',
          marathi: 'जास्त',
          hindi: 'अधिक',
        );

      case 'critical':
        return _localizedText(
          language,
          english: 'Critical',
          marathi: 'गंभीर',
          hindi: 'गंभीर',
        );

      default:
        return severity;
    }
  }

  // =============================================================
  // LANGUAGE HELPER
  // =============================================================

  String _localizedText(
    String language, {
    required String english,
    required String marathi,
    required String hindi,
  }) {
    switch (language.trim().toLowerCase()) {
      case 'marathi':
      case 'mr':
      case 'mr-in':
      case 'mr_in':
        return marathi;

      case 'hindi':
      case 'hi':
      case 'hi-in':
      case 'hi_in':
        return hindi;

      default:
        return english;
    }
  }

  // =============================================================
  // SHARE ANALYSIS RESULT
  // =============================================================

  Future<void> _shareAnalysis(
    BuildContext context,
    PlantDoctorState state,
  ) async {
    final disease = state.cropDiseaseResponse?.result;

    if (disease == null) {
      _showMessage(context, 'No analysis result available to share');

      return;
    }

    final language = disease.language.isNotEmpty
        ? disease.language
        : state.langType;

    final buffer = StringBuffer();

    buffer.writeln('🌱 Solufine Plant AI Doctor');

    buffer.writeln();

    buffer.writeln(
      '${_localizedText(language, english: 'Crop', marathi: 'पीक', hindi: 'फसल')}: ${disease.cropName}',
    );

    if (disease.name.isNotEmpty)
      buffer.writeln(
        '${_localizedText(language, english: 'Finding', marathi: 'निष्कर्ष', hindi: 'निष्कर्ष')}: ${disease.name}',
      );

    buffer.writeln('Type: ${disease.type}');

    if (disease.confidence > 0)
      buffer.writeln('AI Confidence: ${disease.confidence}%');

    if (disease.severity.isNotEmpty)
      buffer.writeln('Severity: ${_severityLabel(disease.severity, language)}');

    buffer.writeln();

    buffer.writeln(disease.description);

    if (disease.symptoms.isNotEmpty) {
      buffer.writeln();

      buffer.writeln(
        _localizedText(
          language,
          english: disease.type.toLowerCase() == 'growth'
              ? 'Growth nutrients'
              : 'Possible nutrient deficiencies',
          marathi: disease.type.toLowerCase() == 'growth'
              ? 'वाढीसाठी पोषक घटक'
              : 'संभाव्य पोषक घटकांची कमतरता',
          hindi: disease.type.toLowerCase() == 'growth'
              ? 'वृद्धि के लिए पोषक तत्व'
              : 'संभावित पोषक तत्वों की कमी',
        ),
      );

      for (final item in disease.symptoms) {
        buffer.writeln('• $item');
      }
    }

    if (disease.solution.isNotEmpty) {
      buffer.writeln();

      buffer.writeln(
        _localizedText(
          language,
          english: 'Treatments',
          marathi: 'उपाययोजना',
          hindi: 'उपचार',
        ),
      );

      for (final item in disease.solution) {
        buffer.writeln('• $item');
      }
    }

    if (disease.prevention.isNotEmpty) {
      buffer.writeln();

      buffer.writeln(
        _localizedText(
          language,
          english: 'Prevention',
          marathi: 'प्रतिबंधात्मक उपाय',
          hindi: 'रोकथाम',
        ),
      );

      for (final item in disease.prevention) {
        buffer.writeln('• $item');
      }
    }

    buffer.writeln();

    buffer.writeln(_disclaimerText(language));

    try {
      await SharePlus.instance.share(ShareParams(text: buffer.toString()));
    } catch (e) {
      if (!context.mounted) return;

      _showMessage(context, 'Unable to share analysis');
    }
  }

  // =============================================================
  // AI DISCLAIMER
  // =============================================================

  String _disclaimerText(String language) {
    return _localizedText(
      language,

      english:
          'This is an AI-generated assessment. '
          'Consult an agricultural expert before treatment.',

      marathi:
          'हा AI आधारित अंदाज आहे. उपचार करण्यापूर्वी '
          'कृषी तज्ज्ञांचा सल्ला घ्या.',

      hindi:
          'यह AI आधारित आकलन है। उपचार से पहले '
          'कृषि विशेषज्ञ से सलाह लें।',
    );
  }

  Widget _buildDisclaimer(BuildContext context, String language) {
    return Container(
      padding: EdgeInsets.all(12.w),

      decoration: BoxDecoration(
        color: context.appWarning.withValues(alpha: .12),

        borderRadius: BorderRadius.circular(12.r),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.info_outline_rounded,
            color: context.appWarning,
            size: 19.sp,
          ),

          SizedBox(width: 9.w),

          Expanded(
            child: Text(
              _disclaimerText(language),

              style: AppTextStyles.body.copyWith(
                fontSize: 10.5.sp,
                color: context.cardTextColor,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // RECOMMENDED PRODUCTS
  // =============================================================

  Widget _buildProductsCard(
    BuildContext context,
    List<PlantProductEntity> products,
  ) {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(14.w),

      decoration: _cardDecoration(context),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          _buildSectionHeader(
            title: 'Recommended Products',
            icon: Icons.inventory_2_outlined,
            color: context.primaryColor,
          ),

          SizedBox(height: 12.h),

          GridView.builder(
            shrinkWrap: true,

            physics: const NeverScrollableScrollPhysics(),

            itemCount: products.length,

            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10.w,
              mainAxisSpacing: 10.h,
              mainAxisExtent: 130.h,
            ),

            itemBuilder: (context, index) {
              final item = products[index];

              return Container(
                padding: EdgeInsets.all(12.w),

                decoration: BoxDecoration(
                  color: context.appTheme.inputBackground,

                  borderRadius: BorderRadius.circular(18.r),

                  border: Border.all(color: context.borderColor),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Container(
                      width: 34.w,
                      height: 34.w,

                      decoration: BoxDecoration(
                        color: context.appColors.primaryContainer,

                        borderRadius: BorderRadius.circular(10.r),
                      ),

                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 18.sp,
                        color: context.primaryColor,
                      ),
                    ),

                    const Spacer(),

                    Text(
                      item.productName,
                      maxLines: 2,

                      overflow: TextOverflow.ellipsis,

                      style: AppTextStyles.body.copyWith(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w700,
                        color: context.cardTextColor,
                      ),
                    ),

                    SizedBox(height: 4.h),

                    Text(
                      item.micronutrientName,
                      maxLines: 2,

                      overflow: TextOverflow.ellipsis,

                      style: AppTextStyles.body.copyWith(
                        fontSize: 10.sp,
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // =============================================================
  // ERROR CARD
  // =============================================================

  Widget _buildErrorCard(BuildContext context, PlantDoctorState state) {
    return Container(
      width: double.infinity,

      padding: EdgeInsets.all(16.w),

      decoration: _cardDecoration(context),

      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: context.appColors.error,
            size: 34.sp,
          ),

          SizedBox(height: 10.h),

          Text(
            state.errorMessage.isNotEmpty
                ? state.errorMessage
                : 'Unable to analyze plant',

            textAlign: TextAlign.center,

            style: AppTextStyles.body.copyWith(
              fontSize: 12.sp,
              color: context.cardTextColor,
            ),
          ),

          SizedBox(height: 10.h),

          TextButton.icon(
            onPressed: () {
              _submitAnalysis(context);
            },

            icon: const Icon(Icons.refresh_rounded),

            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // LOADING OVERLAY
  // =============================================================

  Widget _buildLoadingOverlay(BuildContext context, PlantDoctorState state) {
    return AbsorbPointer(
      absorbing: true,

      child: Container(
        color: Colors.black.withValues(alpha: 0.35),

        alignment: Alignment.center,

        child: Container(
          width: 240.w,

          padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 26.h),

          decoration: BoxDecoration(
            color: context.cardBackgroundColor,

            borderRadius: BorderRadius.circular(22.r),
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              SizedBox(
                width: 50.w,
                height: 50.w,

                child: CircularProgressIndicator(
                  color: context.primaryColor,

                  strokeWidth: 3,
                ),
              ),

              SizedBox(height: 18.h),

              Text(
                state.loadingMessage.isNotEmpty
                    ? state.loadingMessage
                    : 'Analyzing Plant...',

                textAlign: TextAlign.center,

                style: AppTextStyles.body.copyWith(
                  fontSize: 15.sp,

                  fontWeight: FontWeight.w700,

                  color: context.primaryColor,
                ),
              ),

              SizedBox(height: 8.h),

              Text(
                'AI is examining your plant image',

                textAlign: TextAlign.center,

                style: AppTextStyles.body.copyWith(
                  fontSize: 11.sp,

                  color: context.secondaryTextColor,

                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget _buildLoadingOverlay(BuildContext context) {
  //   return AbsorbPointer(
  //     absorbing: true,

  //     child: Container(
  //       color: Colors.black.withOpacity(.35),

  //       alignment: Alignment.center,

  //       child: Container(
  //         width: 240.w,

  //         padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 26.h),

  //         decoration: BoxDecoration(
  //           color: context.cardBackgroundColor,
  //           borderRadius: BorderRadius.circular(22.r),
  //         ),

  //         child: Column(
  //           mainAxisSize: MainAxisSize.min,

  //           children: [
  //             SizedBox(
  //               width: 50.w,
  //               height: 50.w,

  //               child: CircularProgressIndicator(
  //                 color: context.primaryColor,
  //                 strokeWidth: 3,
  //               ),
  //             ),

  //             SizedBox(height: 18.h),

  //             Text(
  //               'Analyzing Plant...',

  //               style: AppTextStyles.body.copyWith(
  //                 fontSize: 15.sp,
  //                 fontWeight: FontWeight.w700,
  //                 color: context.primaryColor,
  //               ),
  //             ),

  //             SizedBox(height: 8.h),

  //             Text(
  //               'AI is examining your plant image',

  //               textAlign: TextAlign.center,

  //               style: AppTextStyles.body.copyWith(
  //                 fontSize: 11.sp,
  //                 color: context.secondaryTextColor,
  //                 height: 1.5,
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //     ),
  //   );
  // }

  // =============================================================
  // COMMON MESSAGE
  // =============================================================

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // =============================================================
  // COMMON CARD DECORATION
  // =============================================================

  BoxDecoration _cardDecoration(BuildContext context) {
    return BoxDecoration(
      color: context.cardBackgroundColor,

      borderRadius: BorderRadius.circular(22.r),

      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(.05),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}
