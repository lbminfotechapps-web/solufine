import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';

import 'package:solufine/core/utility/widgets/custom_appbar.dart';
import 'package:solufine/core/secure_storage/secure_storage.dart';

import '../../domain/entities/submitted_quiz_entity.dart';

import '../bloc/quiz_bloc.dart';
import '../bloc/quiz_event.dart';
import '../bloc/quiz_state.dart';

class QuizAnswerList extends StatelessWidget {
  final int? loginUserId;
  final String articleId;

  const QuizAnswerList({
    super.key,
    this.loginUserId,
    this.articleId = '',
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.instance<QuizBloc>(),
      child: _QuizAnswerListView(
        loginUserId: loginUserId,
        articleId: articleId,
      ),
    );
  }
}

class _QuizAnswerListView extends StatefulWidget {
  final int? loginUserId;
  final String articleId;

  const _QuizAnswerListView({
    this.loginUserId,
    required this.articleId,
  });

  @override
  State<_QuizAnswerListView> createState() =>
      _QuizAnswerListViewState();
}

class _QuizAnswerListViewState
    extends State<_QuizAnswerListView> {

  String? _sessionError;
  bool _isLoadingSession = true;

  @override
  void initState() {
    super.initState();
    _getSubmittedQuiz();
  }

  // =================================================
  // GET SUBMITTED QUIZ API
  // =================================================

  Future<void> _getSubmittedQuiz() async {

    setState(() {
      _sessionError = null;
      _isLoadingSession = true;
    });

    try {

      int? loginUserId = widget.loginUserId;

      // GET LOGIN USER ID FROM SECURE STORAGE
      if (loginUserId == null || loginUserId <= 0) {

        final userData =
            await SecureStorage.instance.getUserData();

        loginUserId = int.tryParse(
          userData?['user_id']?.toString().trim() ?? '',
        );
      }

      if (!mounted) return;

      // VALIDATE LOGIN USER ID
      if (loginUserId == null || loginUserId <= 0) {

        debugPrint('LOGIN USER ID NOT FOUND');

        setState(() {
          _isLoadingSession = false;
          _sessionError = 'Login user ID not found';
        });

        return;
      }

      debugPrint('================================');
      debugPrint('GET SUBMITTED QUIZ');
      debugPrint('LOGIN USER ID: $loginUserId');
      debugPrint('ARTICLE ID: ${widget.articleId}');
      debugPrint('================================');

      // DISPATCH API EVENT
      context.read<QuizBloc>().add(
        GetSubmittedQuizEvent(
          loginUserId: loginUserId,
          articleId: widget.articleId,
        ),
      );

      setState(() {
        _isLoadingSession = false;
      });

    } catch (e, stackTrace) {

      debugPrint('GET USER DATA ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isLoadingSession = false;
        _sessionError = 'Unable to retrieve login details';
      });
    }
  }

  // =================================================
  // FORMAT DATE
  // =================================================

  String _formatDate(String date) {

    if (date.isEmpty ||
        date.startsWith('0000-00-00')) {
      return '-';
    }

    final parsedDate = DateTime.tryParse(date);

    if (parsedDate == null) {
      return date;
    }

    return DateFormat('dd/MM/yyyy').format(parsedDate);
  }

  // =================================================
  // FORMAT SCORE
  // =================================================

  String _formatScore(double score) {

    if (!score.isFinite) {
      return '-';
    }

    if (score == score.truncateToDouble()) {
      return score.toStringAsFixed(0);
    }

    return score.toStringAsFixed(2);
  }

  // =================================================
  // MAIN UI
  // =================================================

  @override
  Widget build(BuildContext context) {

    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,

      appBar: const CustomAppBar(
        title: 'Quiz Answer List',
        showBackButton: true,
      ),

      body: BlocBuilder<QuizBloc, QuizState>(
        builder: (context, state) {

          // LOADING LOGIN SESSION
          if (_isLoadingSession) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // LOGIN SESSION ERROR
          if (_sessionError != null) {
            return _buildErrorView(
              context,
              _sessionError!,
            );
          }

          // INITIAL OR API LOADING
          if (state.submittedQuizStatus ==
                  QuizStatus.initial ||
              state.submittedQuizStatus ==
                  QuizStatus.loading) {

            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // API FAILURE
          if (state.submittedQuizStatus ==
              QuizStatus.failure) {

            return _buildErrorView(
              context,
              state.submittedQuizErrorMessage,
            );
          }

          // API SUCCESS
          final quizzes =
              state.submittedQuizResponse?.result ?? [];

          // EMPTY LIST
          if (quizzes.isEmpty) {
            return _buildEmptyView(context);
          }

          // QUIZ LIST
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // TOTAL SUBMITTED QUIZZES
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  14, 12, 14, 6,
                ),
                child: Text(
                  'Submitted Quizzes (${quizzes.length})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),

              // QUIZ LIST
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    12, 5, 12, 12,
                  ),

                  itemCount: quizzes.length,

                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 10),

                  itemBuilder: (context, index) {

                    final quiz = quizzes[index];

                    return _buildQuizCard(
                      context,
                      quiz,
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // =================================================
  // ERROR VIEW
  // =================================================

  Widget _buildErrorView(
    BuildContext context,
    String message,
  ) {

    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            Icon(
              Icons.error_outline,
              size: 45,
              color: colors.error,
            ),

            const SizedBox(height: 10),

            Text(
              message.isNotEmpty
                  ? message
                  : 'Something went wrong. Please try again.',

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 13,
                color: colors.onSurface,
              ),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: _getSubmittedQuiz,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // =================================================
  // EMPTY VIEW
  // =================================================

  Widget _buildEmptyView(BuildContext context) {

    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          Icon(
            Icons.quiz_outlined,
            size: 55,
            color: colors.outline,
          ),

          const SizedBox(height: 10),

          const Text(
            'No submitted quizzes found',
            style: TextStyle(
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 8),

          TextButton(
            onPressed: _getSubmittedQuiz,
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  // =================================================
  // QUIZ CARD
  // =================================================

  Widget _buildQuizCard(
    BuildContext context,
    SubmittedQuizEntity quiz,
  ) {

    final colors = Theme.of(context).colorScheme;

    final progress = quiz.score.isFinite
        ? (quiz.score / 100).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final scoreColor = quiz.score >= 50
        ? Colors.green.shade700
        : Colors.orange.shade800;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: colors.outlineVariant,
          width: 0.8,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // QUIZ SUMMARY
          Padding(
            padding: const EdgeInsets.all(12),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // QUIZ NAME AND SCORE
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [

                          // QUIZ NAME
                          Text(
                            quiz.quizName,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),

                          const SizedBox(height: 5),

                          // QUIZ DATE
                          Row(
                            children: [

                              Icon(
                                Icons.calendar_month_outlined,
                                size: 14,
                                color: colors.onSurfaceVariant,
                              ),

                              const SizedBox(width: 5),

                              Text(
                                _formatDate(quiz.createdDate),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // SCORE
                    Column(
                      children: [

                        Text(
                          '${_formatScore(quiz.score)}%',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: scoreColor,
                          ),
                        ),

                        Text(
                          'Score',
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // QUESTION STATISTICS
                Row(
                  children: [

                    // TOTAL QUESTIONS
                    Expanded(
                      child: _buildStatCard(
                        title: 'Total Questions',
                        value: quiz.totalQuestions.toString(),
                        color: colors.primary,
                        icon: Icons.quiz_outlined,
                      ),
                    ),

                    const SizedBox(width: 7),

                    // CORRECT ANSWERS
                    Expanded(
                      child: _buildStatCard(
                        title: 'Correct',
                        value: quiz.correctAnswers.toString(),
                        color: Colors.green.shade700,
                        icon: Icons.check_circle_outline,
                      ),
                    ),

                    const SizedBox(width: 7),

                    // WRONG ANSWERS
                    Expanded(
                      child: _buildStatCard(
                        title: 'Wrong',
                        value: quiz.wrongAnswers.toString(),
                        color: colors.error,
                        icon: Icons.cancel_outlined,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // SCORE PROGRESS BAR
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),

                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,

                    backgroundColor:
                        colors.outlineVariant.withOpacity(0.5),

                    valueColor:
                        AlwaysStoppedAnimation<Color>(
                      scoreColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            color: colors.outlineVariant,
          ),

          // EXPANDABLE QUESTION ANSWER LIST
          Theme(
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
            ),

            child: ExpansionTile(
              key: PageStorageKey(
                'quiz_${quiz.conductQuizId}',
              ),

              tilePadding: const EdgeInsets.symmetric(
                horizontal: 12,
              ),

              childrenPadding: const EdgeInsets.fromLTRB(
                10, 0, 10, 10,
              ),

              iconColor: colors.primary,

              collapsedIconColor:
                  colors.onSurfaceVariant,

              title: Text(
                'View Answers (${quiz.answers.length})',

                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),

              children: quiz.answers.isEmpty
                  ? [
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'No answers available',
                        ),
                      ),
                    ]
                  : List.generate(
                      quiz.answers.length,
                      (index) {

                        final answer = quiz.answers[index];

                        return _buildAnswerCard(
                          context,
                          answer,
                          index,
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // =================================================
  // STATISTICS CARD
  // =================================================

  Widget _buildStatCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 10,
      ),

      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(8),
      ),

      child: Column(
        children: [

          Icon(
            icon,
            size: 18,
            color: color,
          ),

          const SizedBox(height: 4),

          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            title,
            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // =================================================
  // QUESTION AND SELECTED ANSWER CARD
  // =================================================

  Widget _buildAnswerCard(
    BuildContext context,
    SubmittedQuizAnswerEntity answer,
    int index,
  ) {

    final colors = Theme.of(context).colorScheme;

    final answerColor = answer.isCorrect
        ? Colors.green.shade700
        : colors.error;

    return Container(
      width: double.infinity,

      margin: const EdgeInsets.only(bottom: 8),

      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: answerColor.withOpacity(0.05),

        borderRadius: BorderRadius.circular(8),

        border: Border.all(
          color: answerColor.withOpacity(0.18),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // QUESTION NUMBER
          Text(
            'Question ${index + 1}',

            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 5),

          // QUESTION NAME
          Text(
            answer.questionName,

            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
              color: colors.onSurface,
            ),
          ),

          const SizedBox(height: 10),

          // SELECTED ANSWER
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // CORRECT OR WRONG ICON
              Icon(
                answer.isCorrect
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,

                size: 20,
                color: answerColor,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      'Your Answer',

                      style: TextStyle(
                        fontSize: 10,
                        color: colors.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 3),

                    // ANSWER TEXT
                    Text(
                      answer.answer,

                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: answerColor,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // ANSWER STATUS
                    Text(
                      answer.isCorrect
                          ? 'Correct Answer'
                          : 'Wrong Answer',

                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: answerColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}