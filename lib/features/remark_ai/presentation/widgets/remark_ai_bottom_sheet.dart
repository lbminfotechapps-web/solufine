import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:solufine/core/theme/app_colors.dart';
import 'package:solufine/core/theme/app_theme_context.dart';

import '../../domain/entities/remark_ai_request_entity.dart';

import '../bloc/remark_ai_bloc.dart';
import '../bloc/remark_ai_event.dart';
import '../bloc/remark_ai_state.dart';

// ==========================================
// FORMAT STYLES
// ==========================================

enum _RemarkFormatStyle {
  bullet(
    'Bullet',
    Icons.format_list_bulleted_rounded,
  ),
  numbered(
    'Numbered',
    Icons.format_list_numbered_rounded,
  ),
  paragraph(
    'Paragraph',
    Icons.subject_rounded,
  ),
  checklist(
    'Checklist',
    Icons.checklist_rounded,
  ),
  dash(
    'Dash',
    Icons.horizontal_rule_rounded,
  ),
  plain(
    'Plain Lines',
    Icons.notes_rounded,
  );

  const _RemarkFormatStyle(
    this.label,
    this.icon,
  );

  final String label;
  final IconData icon;
}

// ==========================================
// REMARK AI BOTTOM SHEET
// ==========================================

class RemarkAiBottomSheet extends StatefulWidget {
  final String originalRemark;
  final int maxLength;

  final ValueChanged<String> onRemarkChanged;

  const RemarkAiBottomSheet({
    super.key,
    required this.originalRemark,
    required this.onRemarkChanged,
    this.maxLength = 1000,
  });

  @override
  State<RemarkAiBottomSheet> createState() =>
      _RemarkAiBottomSheetState();
}

class _RemarkAiBottomSheetState
    extends State<RemarkAiBottomSheet> {

  // ==========================================
  // APPLICATION THEME
  // ==========================================

  ColorScheme get colors => context.appColors;

  Color get successColor =>
      colors.brightness == Brightness.dark
          ? AppColors.darkSuccessColor
          : AppColors.successColor;

  // ==========================================
  // VARIABLES
  // ==========================================

  RemarkAiAction? _selectedAction;

  _RemarkFormatStyle _selectedFormat =
      _RemarkFormatStyle.bullet;

  List<String> _formatPoints = [];

  String? _selectedLanguage;
  String? _convertedRemark;
  String? _errorMessage;

  bool _expanded = false;
  bool _requestPending = false;

  bool get _isUpdated =>
      _convertedRemark != null;

  bool get _busy =>
      _requestPending ||
      context.read<RemarkAiBloc>().state.status ==
          RemarkAiStatus.loading;

  final TextEditingController _languageController =
      TextEditingController();

  final ScrollController _formatScrollController =
      ScrollController();

  static const String _otherLanguage =
      'Other language';

  // ==========================================
  // LANGUAGE LIST
  // ==========================================

  static const List<String> _languages = [
    'English',
    'Marathi',
    'Hindi',
    'Gujarati',
    'Kannada',
    'Tamil',
    'Telugu',
    'Bengali',
    'Malayalam',
    'Punjabi',
    'Urdu',
    'Odia',
    'Assamese',
    'Sanskrit',
    'Nepali',
    'Arabic',
    'French',
    'Spanish',
    'German',
    'Italian',
    'Portuguese',
    'Russian',
    'Japanese',
    'Chinese',
    'Korean',
    'Thai',
    'Turkish',
    'Vietnamese',
    'Indonesian',
    _otherLanguage,
  ];

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _languageController.dispose();
    _formatScrollController.dispose();

    super.dispose();
  }

  // ==========================================
  // CHANGE ACTION TAB
  // ==========================================

  void _changeAction(RemarkAiAction action) {
    if (_busy) return;

    // Avoid calling AI repeatedly when Format
    // is already selected and points are available.

    if (_selectedAction == action &&
        action == RemarkAiAction.format &&
        _formatPoints.isNotEmpty) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      if (_selectedAction != action) {
        _formatPoints = [];

        _selectedFormat =
            _RemarkFormatStyle.bullet;
      }

      _selectedAction = action;
      _errorMessage = null;

      if (action == RemarkAiAction.translate) {
        _selectedLanguage = null;

        _languageController.clear();
      }
    });

    // Format automatically generates bullet points.
    // Spelling automatically corrects the remark.
    // Translate waits for language selection.

    if (action != RemarkAiAction.translate) {
      _generateRemark(action);
    }
  }

  // ==========================================
  // CHANGE FORMAT STYLE
  // ==========================================

  void _changeFormat(_RemarkFormatStyle style) {
    if (_busy ||
        _selectedAction != RemarkAiAction.format) {
      return;
    }

    // If AI-generated points are not available,
    // request them using the existing BLoC.

    if (_formatPoints.isEmpty) {
      setState(() {
        _selectedFormat = style;
      });

      _generateRemark(RemarkAiAction.format);

      return;
    }

    // Convert cached points locally.
    // No additional AI API call required.

    final String result = _renderFormat(
      _formatPoints,
      style,
    );

    if (result.characters.length >
        widget.maxLength) {

      _setError(
        'Generated remark exceeds '
        '${widget.maxLength} characters.',
      );

      return;
    }

    setState(() {
      _selectedFormat = style;
      _errorMessage = null;
    });

    _applyConvertedRemark(result);
  }

  // ==========================================
  // CHANGE TRANSLATION LANGUAGE
  // ==========================================

  void _changeLanguage(String? language) {
    if (_busy || language == null) return;

    setState(() {
      _selectedLanguage = language;
      _errorMessage = null;
    });

    if (language != _otherLanguage) {
      _generateRemark(
        RemarkAiAction.translate,
        targetLanguage: language,
      );
    }
  }

  // ==========================================
  // CUSTOM LANGUAGE
  // ==========================================

  void _submitCustomLanguage() {
    if (_busy ||
        _selectedAction != RemarkAiAction.translate ||
        _selectedLanguage != _otherLanguage) {
      return;
    }

    final String language =
        _languageController.text.trim();

    if (language.isEmpty) {
      _setError(
        'Please enter a target language.',
      );

      return;
    }

    _generateRemark(
      RemarkAiAction.translate,
      targetLanguage: language,
    );
  }

  // ==========================================
  // GENERATE AI REMARK
  // ==========================================

  void _generateRemark(
    RemarkAiAction action, {
    String? targetLanguage,
  }) {
    if (_busy) return;

    // First conversion uses original remark.
    // Subsequent conversions use latest result.

    final String remark =
        (_convertedRemark ?? widget.originalRemark)
            .trim();

    final String? language =
        targetLanguage?.trim();

    if (remark.isEmpty) {
      _setError(
        'Please enter your remark.',
      );

      return;
    }

    if (remark.characters.length >
        widget.maxLength) {

      _setError(
        'Maximum ${widget.maxLength} characters allowed.',
      );

      return;
    }

    if (action == RemarkAiAction.translate &&
        (language == null || language.isEmpty)) {

      _setError(
        'Please select or enter the target language.',
      );

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _selectedAction = action;
      _requestPending = true;
      _errorMessage = null;
    });

    context.read<RemarkAiBloc>().add(
      GenerateRemarkAiEvent(
        text: remark,
        action: action,
        maxLength: widget.maxLength,
        targetLanguage:
            action == RemarkAiAction.translate
                ? language
                : null,
      ),
    );
  }

  // ==========================================
  // ERROR HANDLING
  // ==========================================

  void _setError(String message) {
    if (!mounted) return;

    setState(() {
      _requestPending = false;
      _errorMessage = message;
    });
  }

  // ==========================================
  // EXTRACT INDIVIDUAL FORMAT POINTS
  // ==========================================

  List<String> _extractFormatPoints(String text) {
    String formatted = text.trim();

    if (formatted.isEmpty) return [];

    // Normalize line breaks.

    formatted = formatted
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');

    // Separate inline bullet points.

    formatted = formatted.replaceAll(
      RegExp(r'[ \t]+[•●▪◦☐☑][ \t]*'),
      '\n• ',
    );

    // Remove existing bullet, numbered,
    // dash and checklist prefixes.

    final List<String> points = formatted
        .split('\n')
        .map((line) {
          String value = line.trim();

          value = value.replaceFirst(
            RegExp(
              r'^(?:[-*][ \t]+\[[ xX]\][ \t]*|[•●▪◦☐☑][ \t]*|[-*–—][ \t]+|\d+[.)][ \t]+)',
            ),
            '',
          );

          return value.trim();
        })
        .where((line) => line.isNotEmpty)
        .toList();

    return points;
  }

  // ==========================================
  // RENDER SELECTED FORMAT STYLE
  // ==========================================

  String _renderFormat(
    List<String> points,
    _RemarkFormatStyle style,
  ) {
    if (points.isEmpty) return '';

    switch (style) {

      // BULLET POINTS

      case _RemarkFormatStyle.bullet:
        return points
            .map((point) => '• $point')
            .join('\n');

      // NUMBERED LIST

      case _RemarkFormatStyle.numbered:
        return List.generate(
          points.length,
          (index) =>
              '${index + 1}. ${points[index]}',
        ).join('\n');

      // PARAGRAPH

      case _RemarkFormatStyle.paragraph:
        return points.join(' ');

      // CHECKLIST

      case _RemarkFormatStyle.checklist:
        return points
            .map((point) => '☐ $point')
            .join('\n');

      // DASH FORMAT

      case _RemarkFormatStyle.dash:
        return points
            .map((point) => '– $point')
            .join('\n');

      // PLAIN LINES

      case _RemarkFormatStyle.plain:
        return points.join('\n');
    }
  }

  // ==========================================
  // APPLY CONVERTED REMARK
  // ==========================================

  void _applyConvertedRemark(String result) {
    if (!mounted) return;

    final String remark = result.trim();

    if (remark.isEmpty) {
      _setError(
        'AI returned an empty remark. '
        'Please try again.',
      );

      return;
    }

    if (remark.characters.length >
        widget.maxLength) {

      _setError(
        'Generated remark exceeds '
        '${widget.maxLength} characters.',
      );

      return;
    }

    setState(() {
      _convertedRemark = remark;
      _requestPending = false;
      _errorMessage = null;
    });

    // Automatically update main remark field.

    widget.onRemarkChanged(remark);

    debugPrint(
      'AI REMARK CONVERTED SUCCESSFULLY',
    );
  }

  // ==========================================
  // HANDLE AI RESPONSE
  // ==========================================

  void _handleAiState(
    BuildContext context,
    RemarkAiState state,
  ) {
    if (!mounted || !_requestPending) return;

    // FAILURE

    if (state.status == RemarkAiStatus.failure) {

      _setError(
        state.errorMessage ??
            'Unable to convert remark. '
                'Please try again.',
      );

      return;
    }

    // SUCCESS

    if (state.status != RemarkAiStatus.success) {
      return;
    }

    final String generatedRemark =
        state.generatedRemark.trim();

    if (generatedRemark.isEmpty) {
      _setError(
        'AI returned an empty remark. '
        'Please try again.',
      );

      return;
    }

    // FORMAT ACTION

    if (_selectedAction == RemarkAiAction.format) {

      // Cache AI-generated points.

      _formatPoints = _extractFormatPoints(
        generatedRemark,
      );

      // Render using selected style.

      final String formattedRemark =
          _renderFormat(
        _formatPoints,
        _selectedFormat,
      );

      _applyConvertedRemark(
        formattedRemark,
      );

    } else {

      // SPELLING AND TRANSLATION

      _applyConvertedRemark(
        generatedRemark,
      );
    }
  }

  // ==========================================
  // MAIN BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {

    return BlocConsumer<
        RemarkAiBloc,
        RemarkAiState>(

      listener: _handleAiState,

      builder: (context, state) {

        final bool isLoading =
            _requestPending ||
            state.status == RemarkAiStatus.loading;

        return PopScope(
          canPop: !isLoading,

          child: AnimatedPadding(
            duration: const Duration(
              milliseconds: 180,
            ),

            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context)
                  .viewInsets
                  .bottom,
            ),

            child: FractionallySizedBox(
              heightFactor: 0.88,

              child: SafeArea(
                top: false,

                child: Padding(
                  padding:
                      const EdgeInsets.fromLTRB(
                    16, 8, 16, 14,
                  ),

                  child: Column(
                    children: [

                      _buildDragHandle(),

                      const SizedBox(height: 12),

                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.zero,

                          physics:
                              const BouncingScrollPhysics(),

                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior
                                  .onDrag,

                          children: [

                            // HEADER

                            _buildHeader(isLoading),

                            const SizedBox(height: 14),

                            Divider(
                              height: 1,
                              color: colors.outlineVariant,
                            ),

                            const SizedBox(height: 16),

                            // ORIGINAL REMARK

                            _buildOriginalRemark(),

                            const SizedBox(height: 18),

                            Text(
                              'Choose an action',

                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),

                            const SizedBox(height: 10),

                            // ACTION TABS

                            _buildActionTabs(isLoading),

                            const SizedBox(height: 12),

                            _buildActionDescription(),

                            // ========================
                            // FORMAT STYLE SELECTOR
                            // ONLY FOR FORMAT TAB
                            // ========================

                            if (_selectedAction ==
                                RemarkAiAction.format)
                              ...[

                                const SizedBox(height: 14),

                                _buildFormatSelector(
                                  isLoading,
                                ),
                              ],

                            // ========================
                            // LANGUAGE SELECTOR
                            // ONLY FOR TRANSLATE TAB
                            // ========================

                            if (_selectedAction ==
                                RemarkAiAction.translate)
                              ...[

                                const SizedBox(height: 14),

                                _buildLanguageInput(
                                  isLoading,
                                ),
                              ],

                            const SizedBox(height: 18),

                            // CONVERTED REMARK

                            _buildConvertedRemark(
                              isLoading,
                            ),

                            // ERROR

                            if (_errorMessage != null)
                              ...[

                                const SizedBox(height: 14),

                                _buildError(
                                  _errorMessage!,
                                ),
                              ],

                            const SizedBox(height: 12),
                          ],
                        ),
                      ),

                      // ONLY DONE BUTTON

                      if (_isUpdated && !isLoading)
                        ...[

                          const SizedBox(height: 10),

                          _buildDoneButton(),

                          const SizedBox(height: 10),
                        ],

                      _buildFooter(isLoading),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // DRAG HANDLE
  // ==========================================

  Widget _buildDragHandle() {
    return Container(
      height: 4,
      width: 38,

      decoration: BoxDecoration(
        color: colors.outlineVariant,

        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _buildHeader(bool isLoading) {

    return Row(
      children: [

        Container(
          height: 46,
          width: 46,

          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,

              colors: [
                colors.primary,
                colors.secondary,
              ],
            ),

            borderRadius:
                BorderRadius.circular(14),

            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(
                  alpha: 0.20,
                ),

                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),

          child: Icon(
            Icons.auto_awesome_rounded,
            color: colors.onPrimary,
            size: 24,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Text(
                'AI Remark Assistant',

                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                'Improve your writing instantly',

                style: TextStyle(
                  fontSize: 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        IconButton(
          tooltip: 'Close',

          onPressed: isLoading
              ? null
              : () => Navigator.pop(context),

          icon: const Icon(
            Icons.close_rounded,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // ORIGINAL REMARK
  // ==========================================

  Widget _buildOriginalRemark() {

    return Container(
      width: double.infinity,

      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest
            .withValues(alpha: 0.35),

        borderRadius:
            BorderRadius.circular(15),

        border: Border.all(
          color: colors.outlineVariant,
        ),
      ),

      child: Column(
        children: [

          CheckboxListTile(
            value: _expanded,

            onChanged: (value) {
              setState(() {
                _expanded = value ?? false;
              });
            },

            dense: true,

            activeColor: colors.primary,
            checkColor: colors.onPrimary,

            controlAffinity:
                ListTileControlAffinity.leading,

            contentPadding:
                const EdgeInsets.symmetric(
              horizontal: 8,
            ),

            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(15),
            ),

            title: Text(
              'Original Remark',

              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),

            subtitle: Text(
              _expanded
                  ? 'Uncheck to hide original remark'
                  : 'Check to view original remark',

              style: TextStyle(
                fontSize: 11,
                color: colors.onSurfaceVariant,
              ),
            ),

            secondary: AnimatedRotation(
              turns: _expanded ? 0.5 : 0,

              duration: const Duration(
                milliseconds: 200,
              ),

              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),

          // EXPANDABLE ORIGINAL REMARK

          AnimatedSize(
            duration: const Duration(
              milliseconds: 220,
            ),

            curve: Curves.easeInOut,

            alignment: Alignment.topCenter,

            child: _expanded

                ? Padding(
                    padding:
                        const EdgeInsets.fromLTRB(
                      14, 0, 14, 14,
                    ),

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,

                      children: [

                        Divider(
                          color: colors.outlineVariant,
                        ),

                        SelectableText(
                          widget.originalRemark,

                          style: TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: colors.onSurface,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          '${widget.originalRemark.characters.length}'
                          ' / ${widget.maxLength}',

                          textAlign: TextAlign.end,

                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )

                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HORIZONTAL ACTION TABS
  // ==========================================

  Widget _buildActionTabs(bool isLoading) {

    return Container(
      padding: const EdgeInsets.all(5),

      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest
            .withValues(alpha: 0.60),

        borderRadius:
            BorderRadius.circular(16),
      ),

      child: Row(
        children: [

          Expanded(
            child: _buildTab(
              action: RemarkAiAction.format,

              icon:
                  Icons.format_list_bulleted_rounded,

              title: 'Format',

              disabled: isLoading,
            ),
          ),

          const SizedBox(width: 5),

          Expanded(
            child: _buildTab(
              action: RemarkAiAction.spelling,

              icon: Icons.spellcheck_rounded,

              title: 'Spelling',

              disabled: isLoading,
            ),
          ),

          const SizedBox(width: 5),

          Expanded(
            child: _buildTab(
              action: RemarkAiAction.translate,

              icon: Icons.translate_rounded,

              title: 'Translate',

              disabled: isLoading,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SINGLE ACTION TAB
  // ==========================================

  Widget _buildTab({
    required RemarkAiAction action,
    required IconData icon,
    required String title,
    required bool disabled,
  }) {

    final bool selected =
        _selectedAction == action;

    return AnimatedContainer(
      duration: const Duration(
        milliseconds: 200,
      ),

      decoration: BoxDecoration(
        color: selected
            ? colors.primary
            : Colors.transparent,

        borderRadius:
            BorderRadius.circular(12),

        boxShadow: selected

            ? [
                BoxShadow(
                  color: colors.primary.withValues(
                    alpha: 0.20,
                  ),

                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]

            : [],
      ),

      child: Material(
        color: Colors.transparent,

        child: InkWell(
          borderRadius:
              BorderRadius.circular(12),

          onTap: disabled
              ? null
              : () => _changeAction(action),

          child: Padding(
            padding:
                const EdgeInsets.symmetric(
              vertical: 13,
              horizontal: 4,
            ),

            child: Column(
              mainAxisSize: MainAxisSize.min,

              children: [

                Icon(
                  icon,
                  size: 23,

                  color: selected
                      ? colors.onPrimary
                      : colors.primary,
                ),

                const SizedBox(height: 6),

                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,

                    color: selected
                        ? colors.onPrimary
                        : colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // ACTION DESCRIPTION
  // ==========================================

  Widget _buildActionDescription() {

    String description;

    switch (_selectedAction) {

      case RemarkAiAction.format:

        description =
            'Choose your preferred formatting style.';

        break;

      case RemarkAiAction.spelling:

        description =
            'Correct spelling and grammar '
            'in the original language.';

        break;

      case RemarkAiAction.translate:

        description =
            'Choose any target language '
            'to translate automatically.';

        break;

      case null:

        description =
            'Tap an action to improve your remark.';

        break;
    }

    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        Icon(
          Icons.info_outline_rounded,
          size: 17,
          color: colors.primary,
        ),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            description,

            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // HORIZONTAL FORMAT STYLE SELECTOR
  // ==========================================

  Widget _buildFormatSelector(bool isLoading) {

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.fromLTRB(
        12, 12, 12, 8,
      ),

      decoration: BoxDecoration(
        color: colors.primary.withValues(
          alpha: 0.04,
        ),

        borderRadius:
            BorderRadius.circular(15),

        border: Border.all(
          color: colors.primary.withValues(
            alpha: 0.20,
          ),
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          // FORMAT SELECTOR HEADER

          Row(
            children: [

              Icon(
                Icons.tune_rounded,
                size: 18,
                color: colors.primary,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  'Choose format style',

                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),

              Text(
                'Swipe',

                style: TextStyle(
                  fontSize: 11,
                  color: colors.onSurfaceVariant,
                ),
              ),

              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // HORIZONTAL SCROLLABLE FORMAT CARDS

          Scrollbar(
            controller: _formatScrollController,

            thumbVisibility: true,

            radius: const Radius.circular(20),

            thickness: 3,

            child: SingleChildScrollView(
              controller: _formatScrollController,

              scrollDirection: Axis.horizontal,

              physics:
                  const BouncingScrollPhysics(),

              padding:
                  const EdgeInsets.only(bottom: 12),

              child: Row(
                children:
                    _RemarkFormatStyle.values
                        .map((style) {

                  return Padding(
                    padding:
                        const EdgeInsets.only(
                      right: 8,
                    ),

                    child: _buildFormatCard(
                      style: style,
                      isLoading: isLoading,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 4),

          // SELECTED FORMAT INFORMATION

          Row(
            children: [

              Icon(
                Icons.check_circle_outline_rounded,
                size: 14,
                color: colors.primary,
              ),

              const SizedBox(width: 5),

              Expanded(
                child: Text(
                  '${_selectedFormat.label} format selected',

                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: colors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SINGLE FORMAT CARD
  // ==========================================

  Widget _buildFormatCard({
    required _RemarkFormatStyle style,
    required bool isLoading,
  }) {

    final bool selected =
        _selectedFormat == style;

    return Semantics(
      selected: selected,
      button: true,

      child: AnimatedContainer(
        duration: const Duration(
          milliseconds: 180,
        ),

        width: 88,
        height: 86,

        decoration: BoxDecoration(
          color: selected
              ? colors.primary
              : colors.surface,

          borderRadius:
              BorderRadius.circular(13),

          border: Border.all(
            color: selected
                ? colors.primary
                : colors.outlineVariant,
          ),

          boxShadow: selected

              ? [
                  BoxShadow(
                    color: colors.primary.withValues(
                      alpha: 0.18,
                    ),

                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ]

              : [],
        ),

        child: Material(
          color: Colors.transparent,

          child: InkWell(
            borderRadius:
                BorderRadius.circular(13),

            onTap: isLoading

                ? null

                : () {
                    _changeFormat(style);
                  },

            child: Stack(
              children: [

                Center(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    children: [

                      Icon(
                        style.icon,

                        size: 25,

                        color: selected
                            ? colors.onPrimary
                            : colors.primary,
                      ),

                      const SizedBox(height: 8),

                      Text(
                        style.label,

                        maxLines: 1,

                        overflow:
                            TextOverflow.ellipsis,

                        style: TextStyle(
                          fontSize: 11,

                          fontWeight:
                              FontWeight.w600,

                          color: selected
                              ? colors.onPrimary
                              : colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),

                // SELECTED CHECK ICON

                if (selected)

                  Positioned(
                    top: 5,
                    right: 5,

                    child: Icon(
                      Icons.check_circle_rounded,

                      size: 13,

                      color: colors.onPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // LANGUAGE SELECTION
  // ==========================================

  Widget _buildLanguageInput(bool isLoading) {

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: colors.primary.withValues(
          alpha: 0.04,
        ),

        borderRadius:
            BorderRadius.circular(14),

        border: Border.all(
          color: colors.primary.withValues(
            alpha: 0.25,
          ),
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Row(
            children: [

              Icon(
                Icons.language_rounded,
                size: 19,
                color: colors.primary,
              ),

              const SizedBox(width: 8),

              Text(
                'Translate to',

                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,

            padding:
                const EdgeInsets.symmetric(
              horizontal: 12,
            ),

            decoration: BoxDecoration(
              color: colors.surface,

              borderRadius:
                  BorderRadius.circular(12),

              border: Border.all(
                color: colors.outlineVariant,
              ),
            ),

            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedLanguage,

                isExpanded: true,

                menuMaxHeight: 350,

                borderRadius:
                    BorderRadius.circular(14),

                dropdownColor: colors.surface,

                hint: const Text(
                  'Select language',

                  style: TextStyle(
                    fontSize: 13,
                  ),
                ),

                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: colors.primary,
                ),

                items: _languages.map((language) {

                  return DropdownMenuItem<String>(
                    value: language,

                    child: Text(
                      language,

                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurface,
                      ),
                    ),
                  );
                }).toList(),

                onChanged: isLoading
                    ? null
                    : _changeLanguage,
              ),
            ),
          ),

          // CUSTOM LANGUAGE INPUT

          if (_selectedLanguage == _otherLanguage)
            ...[

              const SizedBox(height: 12),

              TextField(
                controller: _languageController,

                enabled: !isLoading,

                textInputAction:
                    TextInputAction.done,

                textCapitalization:
                    TextCapitalization.words,

                onSubmitted: (_) {
                  _submitCustomLanguage();
                },

                decoration: InputDecoration(
                  labelText: 'Enter any language',

                  hintText:
                      'Type your preferred language',

                  prefixIcon: Icon(
                    Icons.language_rounded,
                    color: colors.primary,
                  ),

                  suffixIcon: IconButton(
                    tooltip: 'Translate',

                    onPressed: isLoading
                        ? null
                        : _submitCustomLanguage,

                    icon: Icon(
                      Icons.check_circle_rounded,
                      color: colors.primary,
                    ),
                  ),

                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(12),
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(12),

                    borderSide: BorderSide(
                      color: colors.outlineVariant,
                    ),
                  ),
                ),
              ),
            ],

          const SizedBox(height: 8),

          Text(
            'Translation starts automatically '
            'after language selection or custom '
            'language confirmation.',

            style: TextStyle(
              fontSize: 11,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CONVERTED REMARK
  // ==========================================

  Widget _buildConvertedRemark(bool isLoading) {

    return AnimatedContainer(
      duration: const Duration(
        milliseconds: 250,
      ),

      width: double.infinity,

      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: _isUpdated

            ? colors.primary.withValues(
                alpha: 0.04,
              )

            : colors.surface,

        borderRadius:
            BorderRadius.circular(16),

        border: Border.all(
          color: _isUpdated

              ? colors.primary.withValues(
                  alpha: 0.40,
                )

              : colors.outlineVariant,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          // RESULT HEADER

          Row(
            children: [

              Container(
                width: 34,
                height: 34,

                decoration: BoxDecoration(
                  color: colors.primary.withValues(
                    alpha: 0.10,
                  ),

                  borderRadius:
                      BorderRadius.circular(10),
                ),

                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 19,
                  color: colors.primary,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  'Converted Remark',

                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),

              if (_isUpdated && !isLoading)

                Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: successColor,
                ),
            ],
          ),

          const SizedBox(height: 12),

          Divider(
            height: 1,
            color: colors.outlineVariant,
          ),

          const SizedBox(height: 14),

          // LOADING STATE

          if (isLoading) ...[

            _buildLoading(),

            if (_isUpdated) ...[

              const SizedBox(height: 16),

              Text(
                'Last converted remark',

                style: TextStyle(
                  fontSize: 11,
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 6),
            ],
          ],

          // CONVERTED DATA

          if (_isUpdated) ...[

            SelectableText(
              _convertedRemark!,

              textAlign: TextAlign.start,

              style: TextStyle(
                fontSize: 14,
                height: 1.8,
                fontWeight: FontWeight.w400,
                color: colors.onSurface,
              ),
            ),

            const SizedBox(height: 14),

            Divider(
              height: 1,
              color: colors.outlineVariant,
            ),

            const SizedBox(height: 10),

            Row(
              children: [

                Icon(
                  Icons.check_circle_outline_rounded,
                  color: successColor,
                  size: 15,
                ),

                const SizedBox(width: 5),

                Expanded(
                  child: Text(
                    'Applied to main remark',

                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: successColor,
                    ),
                  ),
                ),

                Text(
                  '${_convertedRemark!.characters.length}'
                  ' / ${widget.maxLength}',

                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],

          // EMPTY STATE

          if (!_isUpdated && !isLoading)

            _buildEmptyResult(),
        ],
      ),
    );
  }

  // ==========================================
  // EMPTY CONVERTED RESULT
  // ==========================================

  Widget _buildEmptyResult() {

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 22,
          horizontal: 10,
        ),

        child: Column(
          children: [

            Container(
              height: 58,
              width: 58,

              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest
                    .withValues(alpha: 0.50),

                shape: BoxShape.circle,
              ),

              child: Icon(
                Icons.description_outlined,
                color: colors.onSurfaceVariant,
                size: 28,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'No converted remark yet',

              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              'Select Format, Spelling or Translate '
              'to convert your remark.',

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // LOADING DESIGN
  // ==========================================

  Widget _buildLoading() {

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,

      children: [

        ClipRRect(
          borderRadius:
              BorderRadius.circular(20),

          child: LinearProgressIndicator(
            color: colors.primary,

            backgroundColor:
                colors.primary.withValues(
              alpha: 0.10,
            ),

            minHeight: 4,
          ),
        ),

        const SizedBox(height: 12),

        Row(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [

            Icon(
              Icons.auto_awesome_rounded,
              color: colors.primary,
              size: 18,
            ),

            const SizedBox(width: 8),

            Flexible(
              child: Text(
                _selectedAction ==
                        RemarkAiAction.translate

                    ? 'Translating your remark...'

                    : _selectedAction ==
                            RemarkAiAction.format

                        ? 'Formatting your remark...'

                        : 'Correcting your remark...',

                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // ERROR DESIGN
  // ==========================================

  Widget _buildError(String message) {

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: colors.errorContainer,

        borderRadius:
            BorderRadius.circular(12),
      ),

      child: Row(
        children: [

          Icon(
            Icons.error_outline_rounded,
            size: 21,
            color: colors.onErrorContainer,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              message,

              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: colors.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DONE BUTTON
  // ==========================================

  Widget _buildDoneButton() {

    return SizedBox(
      width: double.infinity,
      height: 50,

      child: FilledButton.icon(
        onPressed: () {

          if (_busy || !_isUpdated) return;

          FocusScope.of(context).unfocus();

          // Remark is already applied using
          // widget.onRemarkChanged().

          Navigator.pop(context);
        },

        icon: const Icon(
          Icons.check_circle_outline_rounded,
          size: 21,
        ),

        label: const Text(
          'Done',

          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),

        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,

          foregroundColor: colors.onPrimary,

          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // FOOTER
  // ==========================================

  Widget _buildFooter(bool isLoading) {

    return Row(
      mainAxisAlignment:
          MainAxisAlignment.center,

      children: [

        Icon(
          _isUpdated && !isLoading

              ? Icons.check_circle_rounded

              : Icons.auto_awesome_rounded,

          size: 15,

          color: _isUpdated && !isLoading

              ? successColor

              : colors.onSurfaceVariant,
        ),

        const SizedBox(width: 6),

        Flexible(
          child: Text(
            isLoading

                ? 'Please wait for the current conversion.'

                : _isUpdated

                    ? 'Remark automatically applied to your form.'

                    : 'Tap an action to convert your remark.',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 11,

              color: _isUpdated && !isLoading

                  ? successColor

                  : colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}