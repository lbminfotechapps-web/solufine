import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:solufine/core/api_constant/api_client.dart';
import 'package:solufine/core/api_constant/dio_client.dart';

import 'package:solufine/core/theme/app_colors.dart';
import 'package:solufine/core/theme/app_dynamic_colors.dart';
import 'package:solufine/core/utility/widgets/custom_appbar.dart';

import '../../domain/entities/running_expense_entity.dart';
import '../../services/expense_location_service.dart';

import '../bloc/running_expense_bloc.dart';
import '../bloc/running_expense_event.dart';
import '../bloc/running_expense_state.dart';

import '../widgets/expense_category_card.dart';
import '../widgets/expense_attachment_card.dart';

// ============================================================
// BILL ATTACHMENT SOURCE
// ============================================================

enum _BillSource {
  camera,
  gallery,
  pdf,
}

class RunningExpensePage extends StatefulWidget {
  final String userId;
  final int maxBackdatedDays;

  const RunningExpensePage({
    super.key,
    required this.userId,
    this.maxBackdatedDays = 0,
  });

  @override
  State<RunningExpensePage> createState() =>
      _RunningExpensePageState();
}

class _RunningExpensePageState
    extends State<RunningExpensePage> {
  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController _amountController =
      TextEditingController();

  final TextEditingController _remarkController =
      TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  final ExpenseLocationService _locationService =
      ExpenseLocationService();

  static const int _maxAttachmentBytes =
      10 * 1024 * 1024;

  // ============================================================
  // VARIABLES
  // ============================================================

  String? _selectedCategoryId;

  DateTime _expenseDateTime = DateTime.now();

  ExpenseAttachmentEntity? _selfie;
  ExpenseAttachmentEntity? _bill;

  ExpenseLocation? _currentLocation;

  bool _isPickingImage = false;
  bool _isGettingLocation = false;
  bool _isSelectingBillSource = false;

  // Date limit is obtained from the backend.
  int? _allowedBackdatedDays;
  bool _isLoadingDatePolicy = false;
  String? _datePolicyError;

  // ============================================================
  // THEME COLORS
  // ============================================================

  Color get _primary => context.appPrimary;

  Color get _textColor => context.appText;

  Color get _secondaryText => context.appSubText;

  Color get _surface => context.appSurface;

  Color get _border => context.appBorder;

  bool get _isBusy {
    final status =
        context.read<RunningExpenseBloc>().state.submitStatus;

    return _isPickingImage ||
        _isGettingLocation ||
        _isSelectingBillSource ||
        status == ExpenseSubmitStatus.loading ||
        status == ExpenseSubmitStatus.success;
  }

  // ============================================================
  // INITIALIZATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    context.read<RunningExpenseBloc>().add(
      const GetExpenseCategoriesEvent(),
    );

    _loadDatePolicy();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _remarkController.dispose();

    super.dispose();
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = true,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? context.appError
              : context.appPrimary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // ============================================================
  // CHECK PDF ATTACHMENT
  // ============================================================

  bool _isPdfAttachment(ExpenseAttachmentEntity? file) {
    return file?.fileName
            .trim()
            .toLowerCase()
            .endsWith('.pdf') ??
        false;
  }

  // ============================================================
  // FORMAT FILE SIZE
  // ============================================================

  String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }

    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '$bytes B';
  }



  // ============================================================
  // FETCH BACKDATED DATE POLICY
  // ============================================================
  Future<int> _getAllowedBackdatedDays() async {
    final userId = widget.userId.trim();
    if (userId.isEmpty || userId == '0' ||
        userId.toLowerCase() == 'null') {
      throw Exception('Login user not available');
    }

    final response = await DioClient().client.post(
      ApiClient.getExpensesStatus,
      data: {
        'userId': userId,
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );

    final data = response.data is String
        ? jsonDecode(response.data as String)
        : response.data;

    if (data is! Map || data['status'] != true) {
      throw Exception('Unable to fetch expense date limit');
    }

    final result = data['result'];

    if (result is! List || result.isEmpty || result.first is! Map) {
      throw Exception('Expense date limit not available');
    }

    final row = result.first as Map;
    final rawDays = row['allow_day'] ?? row['fld_allow_day_count'];
    final allowDays = int.tryParse(rawDays?.toString() ?? '');

    if (allowDays == null || allowDays < 0) {
      throw Exception('Invalid expense date limit');
    }

    debugPrint('ALLOWED BACKDATED DAYS: $allowDays');
    return allowDays;
  }

  Future<void> _loadDatePolicy() async {
    if (!mounted || _isLoadingDatePolicy) return;

    setState(() {
      _isLoadingDatePolicy = true;
      _datePolicyError = null;
      _allowedBackdatedDays = null;
    });

    try {
      final days = await _getAllowedBackdatedDays();
      if (!mounted) return;

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final firstDate = DateTime(now.year, now.month, now.day - days);
      final selectedDay = DateUtils.dateOnly(_expenseDateTime);

      setState(() {
        _allowedBackdatedDays = days;
        if (selectedDay.isBefore(firstDate) || selectedDay.isAfter(today)) {
          _expenseDateTime = now;
        }
      });
    } catch (e) {
      if (!mounted) return;

      debugPrint('DATE POLICY ERROR: $e');
      setState(() {
        _datePolicyError = 'Unable to load allowed expense dates. Tap Retry.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDatePolicy = false;
        });
      }
    }
  }

  String get _datePolicyText {
    if (_isLoadingDatePolicy) {
      return 'Loading allowed expense dates...';
    }
    if (_datePolicyError != null) {
      return _datePolicyError!;
    }
    final days = _allowedBackdatedDays;
    if (days == null) {
      return 'Expense date limit not available.';
    }
    if (days == 0) {
      return "Only today's expense is allowed.";
    }
    return 'Backdated expenses allowed up to $days days.';
  }

  // ============================================================
  // IMAGE PICKER
  // ============================================================

  Future<void> _pickImage({
    required bool isSelfie,
    required ImageSource source,
  }) async {
    if (_isBusy) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isPickingImage = true;
    });

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        preferredCameraDevice: isSelfie
            ? CameraDevice.front
            : CameraDevice.rear,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (image == null || !mounted) return;

      final fileLength = await image.length();

      if (!mounted) return;

      if (fileLength <= 0 ||
          fileLength > _maxAttachmentBytes) {
        _showMessage(
          'Please select a valid image up to 10 MB',
        );
        return;
      }

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      if (bytes.isEmpty ||
          bytes.lengthInBytes > _maxAttachmentBytes) {
        _showMessage('Invalid image size');
        return;
      }

      final attachment = ExpenseAttachmentEntity(
        fileName: image.name,
        bytes: bytes,
      );

      setState(() {
        if (isSelfie) {
          _selfie = attachment;
        } else {
          _bill = attachment;
        }
      });

    } catch (_) {
      _showMessage(
        'Unable to select image. '
        'Please check camera or gallery permissions.',
      );

    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
    }
  }

  // ============================================================
  // NEW: PDF FILE PICKER
  // ============================================================

  Future<void> _pickPdfBill() async {
    if (_isBusy) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isPickingImage = true;
    });

    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        dialogTitle: 'Select expense bill PDF',
      );

      if (file == null || !mounted) return;

      // CHECK PDF EXTENSION

      if (!file.name.toLowerCase().endsWith('.pdf')) {
        _showMessage('Please select a PDF document');
        return;
      }

      // CHECK FILE SIZE

      final fileSize = await file.length();

      if (!mounted) return;

      if (fileSize == null ||
          fileSize <= 0 ||
          fileSize > _maxAttachmentBytes) {
        _showMessage(
          'Please select a readable PDF up to 10 MB',
        );
        return;
      }

      // READ PDF BYTES

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      if (bytes.length < 5 ||
          bytes.lengthInBytes > _maxAttachmentBytes) {
        _showMessage('Invalid PDF file size');
        return;
      }

      // BASIC PDF HEADER VALIDATION: %PDF-

      final isValidPdf =
          bytes[0] == 0x25 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x44 &&
          bytes[3] == 0x46 &&
          bytes[4] == 0x2D;

      if (!isValidPdf) {
        _showMessage('Selected file is not a valid PDF');
        return;
      }

      // SAVE PDF AS BILL ATTACHMENT

      setState(() {
        _bill = ExpenseAttachmentEntity(
          fileName: file.name,
          bytes: bytes,
        );
      });

      _showMessage(
        'PDF bill attached successfully',
        isError: false,
      );

    } catch (_) {
      _showMessage(
        'Unable to read PDF document. Please try again.',
      );

    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
    }
  }

  // ============================================================
  // UPDATED: BILL SOURCE SELECTION
  // CAMERA / GALLERY / PDF
  // ============================================================

  Future<void> _selectBillSource() async {
    if (_isBusy) return;

    FocusScope.of(context).unfocus();

    _isSelectingBillSource = true;

    _BillSource? source;

    try {
      source = await showModalBottomSheet<_BillSource>(
        context: context,
        backgroundColor: _surface,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,

        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),

        builder: (sheetContext) {
          return SafeArea(
            top: false,

            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                16, 0, 16, 16,
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    'Attach expense bill',

                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: _textColor,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Choose an image or PDF document',

                    style: TextStyle(
                      fontSize: 12,
                      color: _secondaryText,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // CAMERA OPTION

                  _sourceOption(
                    icon: Icons.camera_alt_outlined,
                    title: 'Take photo',
                    subtitle: 'Capture bill using camera',
                    color: _primary,

                    onTap: () {
                      Navigator.pop(
                        sheetContext,
                        _BillSource.camera,
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  // GALLERY OPTION

                  _sourceOption(
                    icon: Icons.photo_library_outlined,
                    title: 'Choose from gallery',
                    subtitle: 'Select existing bill image',
                    color: context.appSecondary,

                    onTap: () {
                      Navigator.pop(
                        sheetContext,
                        _BillSource.gallery,
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  // NEW PDF OPTION

                  _sourceOption(
                    icon: Icons.picture_as_pdf_rounded,
                    title: 'Choose PDF document',
                    subtitle: 'Browse files · Max 10 MB',
                    color: context.appError,

                    onTap: () {
                      Navigator.pop(
                        sheetContext,
                        _BillSource.pdf,
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );

    } finally {
      _isSelectingBillSource = false;
    }

    if (source == null || !mounted) return;

    switch (source) {
      case _BillSource.camera:
        await _pickImage(
          isSelfie: false,
          source: ImageSource.camera,
        );
        break;

      case _BillSource.gallery:
        await _pickImage(
          isSelfie: false,
          source: ImageSource.gallery,
        );
        break;

      case _BillSource.pdf:
        await _pickPdfBill();
        break;
    }
  }

  // ============================================================
  // SOURCE OPTION DESIGN
  // ============================================================

  Widget _sourceOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: context.appBackground,
      borderRadius: BorderRadius.circular(14),

      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),

        child: Padding(
          padding: const EdgeInsets.all(11),

          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,

                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius:
                      BorderRadius.circular(12),
                ),

                child: Icon(
                  icon,
                  color: color,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      title,

                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _textColor,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      subtitle,

                      style: TextStyle(
                        fontSize: 11,
                        color: _secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.chevron_right_rounded,
                color: _secondaryText,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // NEW: PDF ATTACHMENT CARD
  // ============================================================

  Widget _buildPdfBillCard(
    ExpenseAttachmentEntity file,
  ) {
    const pdfColor = AppColors.error;

    final textScale =
        MediaQuery.textScalerOf(context).scale(12) / 12;

    final extraHeight =
        textScale > 1 ? (textScale - 1) * 48 : 0.0;

    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: _selectBillSource,

        child: Container(
          constraints: BoxConstraints(
            minHeight: 76 + extraHeight,
          ),

          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),

            border: Border.all(
              color: _primary.withValues(alpha: 0.65),
            ),
          ),

          child: Row(
            children: [
              const SizedBox(width: 8),

              Container(
                width: 32,
                height: 39,

                decoration: BoxDecoration(
                  color: pdfColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),

                child: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: pdfColor,
                  size: 23,
                ),
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                  ),

                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        file.fileName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,

                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _textColor,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        'PDF · ${_formatFileSize(file.bytes.lengthInBytes)}',

                        style: TextStyle(
                          fontSize: 10,
                          color: _secondaryText,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: _primary,
                            size: 12,
                          ),

                          const SizedBox(width: 3),

                          Expanded(
                            child: Text(
                              'Attached',

                              style: TextStyle(
                                color: _primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              IconButton(
                tooltip: 'Remove PDF',

                onPressed: () {
                  setState(() {
                    _bill = null;
                  });
                },

                visualDensity: VisualDensity.compact,

                padding: EdgeInsets.zero,

                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 44,
                ),

                icon: Icon(
                  Icons.cancel_rounded,
                  size: 19,
                  color: _secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BACKDATED DATE POLICY
  // ============================================================

  DateTime _firstAllowedDate() {
    final now = DateTime.now();

    final days = _allowedBackdatedDays ?? 0;

    return DateTime(
      now.year,
      now.month,
      now.day - days,
    );
  }

  // ============================================================
  // DATE PICKER
  // ============================================================

  Future<void> _selectDate() async {
    if (_isBusy || _isLoadingDatePolicy) return;

    if (_allowedBackdatedDays == null) {
      await _loadDatePolicy();
      if (!mounted || _isBusy || _allowedBackdatedDays == null) return;
    }

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final firstDate = _firstAllowedDate();

    final selectedDate = DateTime(
      _expenseDateTime.year,
      _expenseDateTime.month,
      _expenseDateTime.day,
    );

    final initialDate =
        selectedDate.isBefore(firstDate) ||
                selectedDate.isAfter(today)
            ? today
            : selectedDate;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: today,

      builder: (context, child) {
        final theme = Theme.of(context);

        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: _primary,
              onPrimary: context.appOnPrimary,
            ),
          ),

          child: child!,
        );
      },
    );

    if (date == null || !mounted) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      _expenseDateTime.hour,
      _expenseDateTime.minute,
    );

    final currentTime = DateTime.now();

    setState(() {
      _expenseDateTime =
          selected.isAfter(currentTime)
              ? currentTime
              : selected;
    });
  }

  // ============================================================
  // TIME PICKER
  // ============================================================

  Future<void> _selectTime() async {
    if (_isBusy) return;

    final time = await showTimePicker(
      context: context,

      initialTime:
          TimeOfDay.fromDateTime(_expenseDateTime),

      builder: (context, child) {
        final theme = Theme.of(context);

        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: _primary,

              onPrimary: context.appOnPrimary,
            ),
          ),

          child: child!,
        );
      },
    );

    if (time == null || !mounted) return;

    final dateTime = DateTime(
      _expenseDateTime.year,
      _expenseDateTime.month,
      _expenseDateTime.day,
      time.hour,
      time.minute,
    );

    if (dateTime.isAfter(DateTime.now())) {
      _showMessage(
        'Future expense time is not allowed',
      );
      return;
    }

    setState(() {
      _expenseDateTime = dateTime;
    });
  }

  // ============================================================
  // FORM VALIDATION
  // ============================================================

  String? _validateExpense(
    RunningExpenseState state,
  ) {
    if (_isLoadingDatePolicy || _allowedBackdatedDays == null) {
      return 'Please load allowed expense dates before submitting';
    }

    final amount = double.tryParse(
      _amountController.text.trim(),
    );

    // AMOUNT

    if (amount == null ||
        !amount.isFinite ||
        amount <= 0) {
      return 'Please enter a valid expense amount';
    }

    // CATEGORY

    final validCategory =
        state.categoryStatus ==
                ExpenseCategoryStatus.success &&
            state.categories.any(
              (item) =>
                  item.expenseId == _selectedCategoryId,
            );

    if (!validCategory) {
      return 'Please select an expense category';
    }

    // SELFIE

    if (_selfie == null) {
      return 'Please capture your selfie';
    }

    if (_isPdfAttachment(_selfie)) {
      return 'Selfie must be an image';
    }

    if (_selfie!.bytes.isEmpty ||
        _selfie!.bytes.lengthInBytes >
            _maxAttachmentBytes) {
      return 'Invalid selfie attachment';
    }

    // BILL: IMAGE OR PDF

    if (_bill == null) {
      return 'Please attach a bill image or PDF';
    }

    if (_bill!.bytes.isEmpty ||
        _bill!.bytes.lengthInBytes >
            _maxAttachmentBytes) {
      return 'Invalid bill attachment';
    }

    // BACKDATED DATE

    if (_expenseDateTime.isBefore(
      _firstAllowedDate(),
    )) {
      return 'Selected expense date is not allowed';
    }

    // FUTURE DATE

    if (_expenseDateTime.isAfter(DateTime.now())) {
      return 'Future expense date is not allowed';
    }

    // LOGIN USER

    final userId = widget.userId.trim();

    if (userId.isEmpty ||
        userId == '0' ||
        userId.toLowerCase() == 'null') {
      return 'Login user not available';
    }

    return null;
  }

  // ============================================================
  // GET LOCATION AND SUBMIT EXPENSE
  // ============================================================

  Future<void> _submitExpense() async {
    if (_isBusy) return;

    FocusScope.of(context).unfocus();

    final bloc = context.read<RunningExpenseBloc>();

    final validationError =
        _validateExpense(bloc.state);

    if (validationError != null) {
      _showMessage(validationError);
      return;
    }

    setState(() {
      _isGettingLocation = true;
      _currentLocation = null;
    });

    try {
      // GET CURRENT LOCATION

      final location =
          await _locationService.getCurrentLocation();

      if (!mounted || bloc.isClosed) return;

      setState(() {
        _currentLocation = location;
      });

      // VALIDATE AGAIN AFTER LOCATION FETCH

      final validationError =
          _validateExpense(bloc.state);

      if (validationError != null) {
        _showMessage(validationError);
        return;
      }

      final amount = double.parse(
        _amountController.text.trim(),
      );

      // CREATE EXPENSE ENTITY

      final expense = RunningExpenseEntity(
        userId: widget.userId.trim(),

        expenseId: _selectedCategoryId!,

        amount: amount.toStringAsFixed(2),

        expenseDateTime: _expenseDateTime,

        remark: _remarkController.text.trim(),

        // LOCATION PARAMETERS

        lat: location.lat,

        long: location.long,

        geoaddress: location.geoaddress,

        // ATTACHMENTS

        selfie: _selfie!,

        // THIS CAN BE IMAGE OR PDF

        bill: _bill!,
      );

      // CALL SUBMIT API

      if (!bloc.isClosed) {
        bloc.add(
          SubmitRunningExpenseEvent(
            expense: expense,
          ),
        );
      }

    } catch (e) {
      if (!mounted) return;

      _showMessage(
        e.toString().replaceFirst(
          'Exception: ',
          '',
        ),
      );

    } finally {
      if (mounted) {
        setState(() {
          _isGettingLocation = false;
        });
      }
    }
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
        RunningExpenseBloc,
        RunningExpenseState>(

      listenWhen: (previous, current) {
        return previous.submitStatus !=
            current.submitStatus;
      },

      listener: (context, state) {
        if (state.submitStatus ==
            ExpenseSubmitStatus.success) {

          _showMessage(
            state.submitMessage,
            isError: false,
          );

          Navigator.of(context).pop(true);

        } else if (state.submitStatus ==
            ExpenseSubmitStatus.failure) {

          _showMessage(state.submitMessage);
        }
      },

      builder: (context, state) {
        final isSubmitting =
            state.submitStatus ==
                ExpenseSubmitStatus.loading;

        final isBusy = isSubmitting ||
            _isGettingLocation ||
            _isPickingImage ||
            state.submitStatus ==
                ExpenseSubmitStatus.success;

        return PopScope(
          canPop: !isSubmitting &&
              !_isGettingLocation &&
              !_isPickingImage,

          child: Scaffold(
            backgroundColor: context.appBackground,

            appBar: CustomAppBar(
              title: 'Add Expense',
              subtitle: 'Running expense',

              leading: IconButton(
                onPressed: isBusy
                    ? null
                    : () => Navigator.maybePop(context),

                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 19,
                ),
              ),
            ),

            body: SafeArea(
              bottom: false,

              child: AbsorbPointer(
                absorbing: isBusy,

                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior
                          .onDrag,

                  padding: const EdgeInsets.fromLTRB(
                    12, 10, 12, 12,
                  ),

                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 650,
                      ),

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          _buildAmountCard(),

                          const SizedBox(height: 10),

                          _buildCategorySection(state),

                          const SizedBox(height: 12),

                          _buildAttachmentSection(),

                          const SizedBox(height: 10),

                          _buildDateTimeSection(),

                          const SizedBox(height: 10),

                          _buildLocationCard(),

                          const SizedBox(height: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            bottomNavigationBar: _buildSubmitButton(
              isSubmitting: isSubmitting,

              enabled: !isBusy &&
                  !_isLoadingDatePolicy &&
                  _allowedBackdatedDays != null &&
                  state.categoryStatus ==
                      ExpenseCategoryStatus.success &&
                  state.categories.isNotEmpty,
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // AMOUNT CARD
  // ============================================================

  Widget _buildAmountCard() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
      ),

      decoration: BoxDecoration(
        gradient: context.appBackgroundGradient,

        borderRadius: BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color: context.appPrimary.withValues(
              alpha: 0.14,
            ),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -42,

            child: Container(
              width: 110,
              height: 110,

              decoration: BoxDecoration(
                shape: BoxShape.circle,

                color: context.appOnPrimary.withValues(
                  alpha: 0.04,
                ),
              ),
            ),
          ),

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.center,

            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'EXPENSE AMOUNT *',

                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w600,
                        color: context.appOnPrimary.withValues(alpha: 0.75),
                      ),
                    ),

                    const SizedBox(height: 6),

                    Row(
                      children: [
                        Text(
                          '₹',

                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            color: context.appOnPrimary,
                          ),
                        ),

                        const SizedBox(width: 7),

                        Expanded(
                          child: TextField(
                            controller: _amountController,

                            cursorColor: context.appOnPrimary,

                            keyboardType:
                                const TextInputType
                                    .numberWithOptions(
                              decimal: true,
                            ),

                            textInputAction:
                                TextInputAction.done,

                            inputFormatters: [
                              TextInputFormatter.withFunction(
                                (oldValue, newValue) {
                                  final valid = RegExp(
                                    r'^\d{0,10}(\.\d{0,2})?$',
                                  ).hasMatch(newValue.text);

                                  return valid
                                      ? newValue
                                      : oldValue;
                                },
                              ),
                            ],

                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: context.appOnPrimary,
                            ),

                            decoration:
                                InputDecoration(
                              hintText: '0.00',

                              hintStyle: TextStyle(
                                fontSize: 30,
                                color: context.appOnPrimary.withValues(alpha: 0.38),
                                fontWeight: FontWeight.w700,
                              ),

                              filled: false,
                              isDense: true,

                              contentPadding:
                                  EdgeInsets.symmetric(
                                vertical: 4,
                              ),

                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),

                    Divider(
                      height: 10,
                      thickness: 1,

                      color: context.appOnPrimary.withValues(
                        alpha: 0.22,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 16),

              Container(
                width: 45,
                height: 45,

                decoration: BoxDecoration(
                  color: context.appOnPrimary.withValues(
                    alpha: 0.10,
                  ),

                  borderRadius:
                      BorderRadius.circular(14),
                ),

                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  color: context.appOnPrimary.withValues(alpha: 0.75),
                  size: 25,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CATEGORY SECTION
  // ============================================================

  Widget _buildCategorySection(
    RunningExpenseState state,
  ) {
    return _whiteCard(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _sectionHeader(
            title: 'Expense category *',

            trailing: state.categories.isEmpty
                ? null
                : Text(
                    '${state.categories.length} types',

                    style: TextStyle(
                      fontSize: 10,
                      color: _secondaryText,
                    ),
                  ),
          ),

          const SizedBox(height: 9),

          // LOADING

          if (state.categoryStatus ==
                  ExpenseCategoryStatus.initial ||
              state.categoryStatus ==
                  ExpenseCategoryStatus.loading)

            Padding(
              padding: const EdgeInsets.all(20),

              child: Center(
                child: SizedBox(
                  width: 25,
                  height: 25,

                  child: CircularProgressIndicator(
                    color: _primary,
                    strokeWidth: 2.5,
                  ),
                ),
              ),
            )

          // ERROR OR EMPTY CATEGORY

          else if (state.categoryStatus ==
                  ExpenseCategoryStatus.failure ||
              state.categories.isEmpty)

            Center(
              child: Padding(
                padding: const EdgeInsets.all(12),

                child: Column(
                  children: [
                    Icon(
                      Icons.category_outlined,
                      color: _secondaryText,
                      size: 28,
                    ),

                    const SizedBox(height: 6),

                    Text(
                      state.categoryStatus ==
                              ExpenseCategoryStatus.failure
                          ? state.categoryMessage
                          : 'No expense categories available',

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        fontSize: 12,
                        color: _secondaryText,
                      ),
                    ),

                    TextButton.icon(
                      onPressed: () {
                        context
                            .read<RunningExpenseBloc>()
                            .add(
                              const GetExpenseCategoriesEvent(),
                            );
                      },

                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 18,
                      ),

                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )

          // CATEGORY GRID

          else

            LayoutBuilder(
              builder: (context, constraints) {
                final textScale =
                    MediaQuery.textScalerOf(context)
                        .scale(11) / 11;

                final scale =
                    textScale > 1 ? textScale : 1.0;

                const spacing = 6.0;

                final minCardWidth = 72 * scale;

                final columns =
                    ((constraints.maxWidth + spacing) /
                            (minCardWidth + spacing))
                        .floor()
                        .clamp(1, 6)
                        .toInt();

                final itemHeight =
                    78.0 + ((scale - 1) * 35);

                return GridView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,

                  physics:
                      const NeverScrollableScrollPhysics(),

                  itemCount: state.categories.length,

                  gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    mainAxisExtent: itemHeight,
                  ),

                  itemBuilder: (context, index) {
                    final category =
                        state.categories[index];

                    return ExpenseCategoryCard(
                      category: category,

                      isSelected:
                          _selectedCategoryId ==
                              category.expenseId,

                      onTap: () {
                        setState(() {
                          _selectedCategoryId =
                              category.expenseId;
                        });
                      },
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  // ============================================================
  // UPDATED ATTACHMENT SECTION
  // ============================================================

  Widget _buildAttachmentSection() {
    final uploadedCount =
        (_selfie != null ? 1 : 0) +
        (_bill != null ? 1 : 0);

    final isComplete = uploadedCount == 2;

    // SELFIE CARD

    final selfieCard = ExpenseAttachmentCard(
      title: 'Take selfie',
      subtitle: 'Front camera',
      icon: Icons.face_retouching_natural,
      attachment: _selfie,

      onTap: () {
        _pickImage(
          isSelfie: true,
          source: ImageSource.camera,
        );
      },

      onRemove: () {
        setState(() {
          _selfie = null;
        });
      },
    );

    // CHECK BILL TYPE

    final bill = _bill;

   
            final billCard = ExpenseAttachmentCard(
              title: 'Attach bill',

              subtitle: 'Camera / Gallery / PDF',

              icon: Icons.receipt_long_outlined,

              attachment: _bill,

              onTap: _selectBillSource,

              onRemove: () {
                setState(() {
                  _bill = null;
                });
              },
            );


    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 2,
          ),

          child: _sectionHeader(
            title: 'Supporting documents',

            trailing: Row(
              mainAxisSize: MainAxisSize.min,

              children: [
                Icon(
                  isComplete
                      ? Icons.check_circle_rounded
                      : Icons.attach_file_rounded,

                  size: 14,

                  color: isComplete
                      ? _primary
                      : _secondaryText,
                ),

                const SizedBox(width: 4),

                Text(
                  '$uploadedCount / 2 added',

                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,

                    color: isComplete
                        ? _primary
                        : _secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        LayoutBuilder(
          builder: (context, constraints) {
            final scale =
                MediaQuery.textScalerOf(context)
                    .scale(12) / 12;

            if (constraints.maxWidth < 300 ||
                scale > 1.5) {

              return Column(
                children: [
                  selfieCard,
                  const SizedBox(height: 8),
                  billCard,
                ],
              );
            }

            return Row(
              crossAxisAlignment:
                  CrossAxisAlignment.center,

              children: [
                Expanded(child: selfieCard),

                const SizedBox(width: 8),

                Expanded(child: billCard),
              ],
            );
          },
        ),

        const SizedBox(height: 5),

        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 2,
          ),

          child: Text(
            'Bill: Image or PDF · Max 10 MB',

            style: TextStyle(
              fontSize: 10,
              color: _secondaryText,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DATE, TIME AND REMARK SECTION
  // ============================================================

  Widget _buildDateTimeSection() {
    return _whiteCard(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          _sectionHeader(
            title: 'Expense date & time *',
          ),

          const SizedBox(height: 9),

          LayoutBuilder(
            builder: (context, constraints) {
              final scale =
                  MediaQuery.textScalerOf(context)
                      .scale(12) / 12;

              final dateTile = _selectionTile(
                icon: Icons.calendar_month_outlined,

                text: DateFormat('dd MMM yyyy')
                    .format(_expenseDateTime),

                onTap: _selectDate,
              );

              final timeTile = _selectionTile(
                icon: Icons.access_time_rounded,

                text: DateFormat('hh:mm a')
                    .format(_expenseDateTime),

                onTap: _selectTime,
              );

              if (constraints.maxWidth < 250 ||
                  scale > 1.5) {

                return Column(
                  children: [
                    dateTile,

                    const SizedBox(height: 7),

                    timeTile,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: dateTile,
                  ),

                  const SizedBox(width: 7),

                  Expanded(
                    flex: 2,
                    child: timeTile,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 7),

          // DATE POLICY
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_isLoadingDatePolicy)
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _primary,
                  ),
                )
              else
                Icon(
                  _datePolicyError == null
                      ? Icons.info_outline_rounded
                      : Icons.error_outline_rounded,
                  size: 13,
                  color: _datePolicyError == null
                      ? _secondaryText
                      : context.appError,
                ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _datePolicyText,
                  style: TextStyle(
                    fontSize: 10,
                    color: _datePolicyError == null
                        ? _secondaryText
                        : context.appError,
                  ),
                ),
              ),
              if (_datePolicyError != null)
                TextButton(
                  onPressed: _loadDatePolicy,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(48, 34),
                  ),
                  child: const Text('Retry'),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // REMARK

          TextField(
            controller: _remarkController,

            minLines: 1,
            maxLines: 3,

            textCapitalization:
                TextCapitalization.sentences,

            style: TextStyle(
              fontSize: 12,
              color: _textColor,
            ),

            decoration: InputDecoration(
              hintText: 'Add note (optional)',

              hintStyle: TextStyle(
                fontSize: 12,
                color: _secondaryText,
              ),

              filled: true,

              fillColor: context.appBackground,

              isDense: true,

              prefixIcon: Icon(
                Icons.edit_note_rounded,
                color: _primary,
                size: 20,
              ),

              prefixIconConstraints:
                  const BoxConstraints(
                minHeight: 40,
                minWidth: 40,
              ),

              contentPadding:
                  const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),

              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(11),

                borderSide: BorderSide(
                  color: _border,
                ),
              ),

              enabledBorder: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(11),

                borderSide: BorderSide(
                  color: _border,
                ),
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(11),

                borderSide: BorderSide(
                  color: _primary,
                  width: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOCATION CARD
  // ============================================================

  Widget _buildLocationCard() {
    final location = _currentLocation;

    final hasLocation = location != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),

      width: double.infinity,

      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: Color.alphaBlend(
          _primary.withValues(alpha: 0.08),
          _surface,
        ),

        borderRadius: BorderRadius.circular(13),

        border: Border.all(
          color: _primary.withValues(
            alpha: 0.20,
          ),
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.center,

        children: [
          Container(
            width: 36,
            height: 36,

            decoration: BoxDecoration(
              color: _primary.withValues(
                alpha: 0.10,
              ),

              borderRadius:
                  BorderRadius.circular(11),
            ),

            child: _isGettingLocation
                ? Center(
                    child: SizedBox(
                      width: 19,
                      height: 19,

                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _primary,
                      ),
                    ),
                  )
                : Icon(
                    hasLocation
                        ? Icons.location_on_rounded
                        : Icons.my_location_rounded,

                    color: _primary,
                    size: 22,
                  ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  _isGettingLocation
                      ? 'Getting your location...'
                      : hasLocation
                          ? 'Location captured'
                          : 'Automatic location capture',

                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _primary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  _isGettingLocation
                      ? 'Fetching GPS and current address'
                      : location != null
                          ? location.geoaddress
                          : 'GPS and address will be captured '
                              'when you submit.',

                  style: TextStyle(
                    fontSize: 10.5,
                    color: _secondaryText,
                  ),

                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          if (hasLocation && !_isGettingLocation)
            Icon(
              Icons.check_circle_rounded,
              color: _primary,
              size: 20,
            ),
        ],
      ),
    );
  }

  // ============================================================
  // DATE AND TIME TILE
  // ============================================================

  Widget _selectionTile({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return Material(
      color: context.appBackground,

      borderRadius: BorderRadius.circular(11),

      child: InkWell(
        onTap: onTap,

        borderRadius: BorderRadius.circular(11),

        child: Container(
          constraints: const BoxConstraints(
            minHeight: 44,
          ),

          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 10,
          ),

          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(11),

            border: Border.all(
              color: _border,
            ),
          ),

          child: Row(
            children: [
              Icon(
                icon,
                color: _primary,
                size: 17,
              ),

              const SizedBox(width: 6),

              Expanded(
                child: Text(
                  text,

                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _textColor,
                  ),
                ),
              ),

              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 15,
                color: _secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // COMMON SECTION HEADER
  // ============================================================

  Widget _sectionHeader({
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,

            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _textColor,
            ),
          ),
        ),

        if (trailing != null) ...[
          const SizedBox(width: 6),
          trailing,
        ],
      ],
    );
  }

  // ============================================================
  // COMMON CARD DESIGN
  // ============================================================

  Widget _whiteCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(11),

      decoration: BoxDecoration(
        color: _surface,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: _border.withValues(
            alpha: 0.65,
          ),
        ),

        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(
              alpha: 0.025,
            ),

            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: child,
    );
  }

  // ============================================================
  // FIXED SUBMIT BUTTON
  // ============================================================

  Widget _buildSubmitButton({
    required bool isSubmitting,
    required bool enabled,
  }) {
    final isLoading =
        _isGettingLocation ||
        isSubmitting ||
        _isPickingImage;

    final buttonText = _isPickingImage
        ? 'Selecting attachment...'
        : _isGettingLocation
            ? 'Getting location...'
            : isSubmitting
                ? 'Submitting expense...'
                : 'Submit Expense';

    return Container(
      padding: const EdgeInsets.fromLTRB(
        12, 8, 12, 8,
      ),

      decoration: BoxDecoration(
        color: _surface,

        border: Border(
          top: BorderSide(
            color: _border.withValues(
              alpha: 0.60,
            ),
          ),
        ),
      ),

      child: SafeArea(
        top: false,

        child: Center(
          heightFactor: 1,

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 650,
            ),

            child: SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed:
                    enabled ? _submitExpense : null,

                style: ElevatedButton.styleFrom(
                  minimumSize:
                      const Size.fromHeight(48),

                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),

                  elevation: 0,

                  backgroundColor: context.appPrimary,

                  foregroundColor: context.appOnPrimary,

                  disabledBackgroundColor:
                      context.appPrimary.withValues(
                    alpha: 0.55,
                  ),

                  disabledForegroundColor:
                      context.appOnPrimary,

                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(13),
                  ),
                ),

                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.center,

                  children: [
                    if (isLoading)
                      SizedBox(
                        height: 18,
                        width: 18,

                        child: CircularProgressIndicator(
                          color: context.appOnPrimary,
                          strokeWidth: 2,
                        ),
                      )
                    else
                      const Icon(
                        Icons.send_rounded,
                        size: 18,
                      ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        buttonText,

                        textAlign: TextAlign.center,

                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    if (!isLoading)
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 19,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
