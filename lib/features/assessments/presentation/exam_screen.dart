import 'dart:async';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../catalog/presentation/course_widgets.dart';
import '../../certificates/presentation/certificates.dart';
import '../../learning/presentation/learning_providers.dart';
import '../domain/assessment.dart';
import 'assessment_providers.dart';
import 'exam_widgets.dart';

class ExamScreen extends ConsumerWidget {
  const ExamScreen({super.key, required this.exam, this.onOpenCertificates});
  final ExamRef exam;
  final VoidCallback? onOpenCertificates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(examSessionProvider(exam));
    return AsyncBody(
      value: session,
      onRetry: () => ref.invalidate(examSessionProvider(exam)),
      loading: Scaffold(appBar: AppBar(), body: const SkeletonList()),
      data: (session) => _ExamFlow(
        // Restart the flow when the server state reloads (e.g. a retake).
        key: ObjectKey(session),
        session: session,
        onOpenCertificates: onOpenCertificates,
      ),
    );
  }
}

enum _Stage { intro, taking, result }

class _ExamFlow extends ConsumerStatefulWidget {
  const _ExamFlow({super.key, required this.session, this.onOpenCertificates});
  final ExamSession session;
  final VoidCallback? onOpenCertificates;

  @override
  ConsumerState<_ExamFlow> createState() => _ExamFlowState();
}

class _ExamFlowState extends ConsumerState<_ExamFlow>
    with WidgetsBindingObserver {
  static const _saveDelay = Duration(milliseconds: 1500);

  late final AssessmentRepository _repository;
  _Stage _stage = _Stage.intro;
  bool _busy = false;
  ExamDraft? _draft;
  Answers _answers = {};
  int _index = 0;
  ExamResult? _result;

  // Timer: a monotonic stopwatch from the server's secondsLeft, re-synced
  // with every save, so a wrong phone clock can't add or remove time.
  // clock.stopwatch(), not Stopwatch(): tests can drive it with fake time.
  final _clock = clock.stopwatch();
  int? _secondsAtSync;
  Timer? _ticker;
  Timer? _saveTimer;
  bool _saving = false;
  bool _dirty = false;
  bool _saveFailed = false;
  final _announced = <int>{};

  ExamSession get _session => widget.session;
  List<Question> get _questions => _session.questions;

  int? get _remaining => _secondsAtSync == null
      ? null
      : (_secondsAtSync! - _clock.elapsed.inSeconds).clamp(0, 1 << 30);

  @override
  void initState() {
    super.initState();
    _repository = ref.read(assessmentRepositoryProvider);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _saveTimer?.cancel();
    if (_stage == _Stage.taking && _dirty) _save().ignore();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_stage != _Stage.taking) return;
    // Save on the way out; re-sync the timer on the way back.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.resumed) {
      _dirty = true;
      _save();
    }
  }

  void _applyDraft(ExamDraft draft) {
    _draft = draft;
    if (draft.secondsLeft case final seconds?) {
      _secondsAtSync = seconds;
      _clock
        ..reset()
        ..start();
    }
  }

  Future<void> _begin() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final draft = _session.draft ?? await _repository.start(_session.ref);
      _applyDraft(draft);
      _answers = {...draft.answers};
      _index = draft.currentIndex.clamp(0, _questions.length - 1);
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      if (mounted) setState(() => _stage = _Stage.taking);
    } catch (error) {
      _toast(denialMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _tick() {
    final left = _remaining;
    if (left == null || !mounted) return;
    setState(() {});
    // Screen readers hear the time at a few thresholds, not every second.
    for (final mark in const [300, 60]) {
      if (left <= mark && _announced.add(mark)) {
        SemanticsService.announce(
          AppLocalizations.of(context).timeLeftAnnouncement(_format(left)),
          Directionality.of(context),
        );
      }
    }
    if (left == 0) _submit(timeUp: true);
  }

  void _answer(Object? value) {
    setState(() {
      final id = _questions[_index].id;
      value == null ? _answers.remove(id) : _answers[id] = value;
    });
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDelay, _save);
  }

  /// One save in flight; changes made meanwhile trigger one more.
  Future<void> _save() async {
    final draft = _draft;
    if (draft == null || !_dirty) return;
    if (_saving) return;
    _saving = true;
    _dirty = false;
    try {
      final saved = await _repository.saveDraft(
        _session.ref,
        draftId: draft.id,
        answers: {..._answers},
        currentIndex: _index,
      );
      _applyDraft(saved);
      if (mounted) setState(() => _saveFailed = false);
    } catch (_) {
      _dirty = true;
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      _saving = false;
    }
    if (_dirty && !_saveFailed) await _save();
  }

  void _go(int index) {
    if (index < 0 || index >= _questions.length) return;
    setState(() => _index = index);
    _dirty = true;
    _saveTimer?.cancel();
    _save();
  }

  Future<void> _submit({bool timeUp = false}) async {
    if (_busy || _stage != _Stage.taking) return;
    final l10n = AppLocalizations.of(context);
    if (!timeUp) {
      final unanswered = _questions.length - _answers.length;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.submitConfirmTitle),
          content: Text(
            unanswered > 0
                ? l10n.submitUnanswered(unanswered)
                : l10n.submitConfirmMessage,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.keepWorking),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.submitAnswers),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    _ticker?.cancel();
    _saveTimer?.cancel();
    setState(() => _busy = true);
    try {
      final result = await _repository.submit(
        _session.ref,
        draftId: _draft!.id,
        answers: {..._answers},
      );
      ref
        ..invalidate(assessmentHubProvider)
        ..invalidate(certificatesProvider);
      refreshLearning(ref, courseId: _session.ref.courseId);
      if (!mounted) return;
      setState(() {
        _result = result;
        _stage = _Stage.result;
      });
      if (timeUp) _toast(l10n.timeUpSubmitted);
    } catch (error) {
      // Submitting is idempotent per draft, so trying again is safe.
      _toast(denialMessage(l10n, error));
      if (!timeUp) {
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _title(BuildContext context) {
    final title = context.pick(_session.title, _session.titleEn);
    final l10n = AppLocalizations.of(context);
    return title.isNotEmpty
        ? title
        : (_session.ref.kind == ExamKind.exam
              ? l10n.courseExam
              : l10n.practiceQuiz);
  }

  @override
  Widget build(BuildContext context) => switch (_stage) {
    _Stage.intro => _intro(context),
    _Stage.taking => _taking(context),
    _Stage.result => _resultView(context),
  };

  Widget _intro(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = _session;
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_jm();
    final instructions = context.pick(s.instructions, s.instructionsEn);
    final canStart =
        s.draft != null || (s.policy.canAttempt && _questions.isNotEmpty);
    return Scaffold(
      appBar: AppBar(title: Text(_title(context))),
      body: ResponsiveContent(
        maxWidth: AppDimensions.readingMaxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        _title(context),
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _Fact(
                      Icons.help_outline_rounded,
                      l10n.questionCount(_questions.length),
                    ),
                    if (s.durationMinutes case final minutes? when minutes > 0)
                      _Fact(Icons.timer_outlined, formatMinutes(l10n, minutes)),
                    _Fact(
                      Icons.flag_outlined,
                      l10n.passingScore(s.passingScore),
                    ),
                    if (s.policy.attemptsRemaining case final left?)
                      _Fact(Icons.replay_rounded, l10n.attemptsLeft(left)),
                    if (!s.allowNavigation)
                      _Fact(Icons.arrow_forward_rounded, l10n.sequentialNote),
                    if (instructions.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(instructions),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (!canStart)
              Card(
                color: theme.colorScheme.surfaceContainerHighest,
                child: ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(
                    _questions.isEmpty
                        ? l10n.noQuestions
                        : blockedMessage(l10n, s.policy, date.format),
                  ),
                ),
              )
            else
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _busy ? null : _begin,
                icon: Icon(
                  s.draft != null
                      ? Icons.play_arrow_rounded
                      : Icons.rocket_launch_outlined,
                ),
                label: Text(s.draft != null ? l10n.resumeExam : l10n.startExam),
              ),
            if (s.durationMinutes != null && s.draft == null && canStart) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.timerStartsNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (s.attempts.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  l10n.previousAttempts,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: Column(
                  children: [
                    for (final a in s.attempts)
                      ListTile(
                        leading: Icon(
                          a.passed
                              ? Icons.check_circle_rounded
                              : Icons.cancel_outlined,
                          color: a.passed
                              ? AppPalette.of(context).success
                              : theme.colorScheme.error,
                        ),
                        title: Text(l10n.scorePercent(a.score.round())),
                        subtitle: a.submittedAt == null
                            ? null
                            : Text(date.format(a.submittedAt!)),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _taking(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final question = _questions[_index];
    final answered = _answers.containsKey(question.id);
    final last = _index == _questions.length - 1;
    final left = _remaining;
    final canNext =
        !last &&
        !(_session.requireAllAnswers && !_session.allowNavigation && !answered);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.leaveExamTitle),
            content: Text(
              left == null ? l10n.leaveExamMessage : l10n.leaveTimedExamMessage,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.keepWorking),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.leave),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) {
          _dirty = true;
          await _save();
          if (context.mounted) Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_title(context), overflow: TextOverflow.ellipsis),
          actions: [
            if (left != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
                child: Semantics(
                  label: l10n.timeLeftAnnouncement(_format(left)),
                  excludeSemantics: true,
                  child: Chip(
                    avatar: const Icon(Icons.timer_outlined, size: 18),
                    label: Text(
                      _format(left),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: left <= 60 ? theme.colorScheme.error : null,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / _questions.length,
              semanticsLabel: l10n.questionOf(_index + 1, _questions.length),
            ),
            if (_saveFailed)
              MaterialBanner(
                content: Text(l10n.answersNotSaved),
                leading: const Icon(Icons.cloud_off_rounded),
                actions: [
                  TextButton(
                    onPressed: () {
                      _dirty = true;
                      _save();
                    },
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            if (_session.allowNavigation && _questions.length > 1)
              SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  itemCount: _questions.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.xs),
                  itemBuilder: (context, i) => ChoiceChip(
                    label: Text('${i + 1}'),
                    tooltip: l10n.goToQuestion(i + 1),
                    selected: i == _index,
                    avatar: _answers.containsKey(_questions[i].id)
                        ? const Icon(Icons.check_rounded, size: 16)
                        : null,
                    onSelected: (_) => _go(i),
                  ),
                ),
              ),
            Expanded(
              child: ResponsiveContent(
                maxWidth: AppDimensions.readingMaxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.questionOf(_index + 1, _questions.length),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    QuestionView(
                      key: ValueKey(question.id),
                      question: question,
                      answer: _answers[question.id],
                      onChanged: _answer,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                if (_session.allowNavigation)
                  IconButton.outlined(
                    tooltip: l10n.previousQuestion,
                    onPressed: _index == 0 ? null : () => _go(_index - 1),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: last
                      ? FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: Text(l10n.submitAnswers),
                        )
                      : FilledButton(
                          onPressed: canNext ? () => _go(_index + 1) : null,
                          child: Text(l10n.nextQuestion),
                        ),
                ),
                if (!last && _session.allowNavigation) ...[
                  const SizedBox(width: AppSpacing.sm),
                  TextButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(l10n.finish),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final result = _result!;
    final byId = {for (final q in _questions) q.id: q};
    final color = result.passed ? palette.success : theme.colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: Text(_title(context))),
      body: ResponsiveContent(
        maxWidth: AppDimensions.readingMaxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    ProgressRing(
                      value: result.score / 100,
                      size: 112,
                      color: color,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        result.passed ? l10n.examPassed : l10n.examNotPassed,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: color,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.correctOfTotal(result.correct, result.total),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      l10n.passingScore(_session.passingScore),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            if (result.certificateId != null &&
                widget.onOpenCertificates != null) ...[
              const SizedBox(height: AppSpacing.md),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.workspace_premium_rounded,
                    color: palette.streak,
                  ),
                  title: Text(l10n.certificateEarned),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: widget.onOpenCertificates,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (result.policy.canAttempt && !result.passed)
              FilledButton.icon(
                onPressed: () =>
                    ref.invalidate(examSessionProvider(_session.ref)),
                icon: const Icon(Icons.replay_rounded),
                label: Text(l10n.tryAgain),
              ),
            if (result.review.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  l10n.reviewAnswers,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final (i, item) in result.review.indexed)
                if (byId[item.questionId] case final question?)
                  ReviewCard(number: i + 1, question: question, item: item),
            ] else ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.reviewHidden,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Row(
      children: [
        ExcludeSemantics(child: Icon(icon, size: 20)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
