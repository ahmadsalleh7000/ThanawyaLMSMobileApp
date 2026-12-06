import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../catalog/presentation/course_widgets.dart';
import '../../assignments/domain/assignment.dart';
import '../../assignments/presentation/assignments.dart';
import '../domain/assessment.dart';
import 'assessment_providers.dart';

enum _Filter { all, exams, quizzes }

class AssessmentsScreen extends ConsumerStatefulWidget {
  const AssessmentsScreen({
    super.key,
    required this.onOpen,
    required this.onOpenAssignment,
  });
  final ValueChanged<ExamRef> onOpen;
  final ValueChanged<AssignmentRef> onOpenAssignment;

  @override
  ConsumerState<AssessmentsScreen> createState() => _AssessmentsScreenState();
}

class _AssessmentsScreenState extends ConsumerState<AssessmentsScreen> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.assessmentsTab),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.examsAndQuizzes),
              Tab(text: l10n.assignmentsTitle),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _exams(context, l10n),
            AssignmentsList(onOpen: widget.onOpenAssignment),
          ],
        ),
      ),
    );
  }

  Widget _exams(BuildContext context, AppLocalizations l10n) {
    return AsyncBody(
      value: ref.watch(assessmentHubProvider),
      onRetry: () => ref.invalidate(assessmentHubProvider),
      loading: const SkeletonList(itemHeight: 120),
      data: (all) {
        final items = all
            .where(
              (i) => switch (_filter) {
                _Filter.all => true,
                _Filter.exams => i.ref.kind == ExamKind.exam,
                _Filter.quizzes => i.ref.kind == ExamKind.quiz,
              },
            )
            .toList();
        return RefreshIndicator(
          onRefresh: () => ref.refresh(assessmentHubProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final filter in _Filter.values)
                    ChoiceChip(
                      label: Text(switch (filter) {
                        _Filter.all => l10n.filterAll,
                        _Filter.exams => l10n.filterExams,
                        _Filter.quizzes => l10n.filterQuizzes,
                      }),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  child: AppStatusView(
                    title: l10n.noAssessmentsTitle,
                    message: l10n.noAssessmentsMessage,
                    icon: Icons.quiz_outlined,
                  ),
                )
              else
                for (final item in items)
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppDimensions.readingMaxWidth,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: HubCard(
                          item: item,
                          onTap: () => widget.onOpen(item.ref),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class HubCard extends StatelessWidget {
  const HubCard({super.key, required this.item, required this.onTap});
  final HubItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final (String status, Color color) = switch (item.result) {
      'passed' => (l10n.statusPassed, palette.success),
      'in_progress' => (l10n.statusInProgress, theme.colorScheme.primary),
      'needs_review' => (l10n.statusNeedsReview, theme.colorScheme.error),
      _ => (l10n.statusNotStarted, theme.colorScheme.onSurfaceVariant),
    };
    final context2 = item.lessonTitle == null
        ? context.pick(item.courseTitle, item.courseTitleEn)
        : '${context.pick(item.courseTitle, item.courseTitleEn)} · ${context.pick(item.lessonTitle, item.lessonTitleEn)}';
    final meta = [
      l10n.questionCount(item.questionCount),
      if (item.durationMinutes case final m? when m > 0) formatMinutes(l10n, m),
      l10n.passingScore(item.passingScore),
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    item.ref.kind == ExamKind.exam
                        ? Icons.workspace_premium_outlined
                        : Icons.quiz_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  Text(
                    item.ref.kind == ExamKind.exam
                        ? l10n.courseExam
                        : l10n.practiceQuiz,
                    style: theme.textTheme.labelMedium,
                  ),
                  Text('•', style: theme.textTheme.labelMedium),
                  Text(
                    item.hasDraft ? l10n.statusInProgress : status,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.pick(item.title, item.titleEn),
                style: theme.textTheme.titleMedium,
              ),
              Text(context2, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.xs),
              Text(meta, style: theme.textTheme.bodySmall),
              if (item.bestScore != null || item.dueAt != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    if (item.bestScore case final best?)
                      l10n.bestScore(best.round()),
                    if (item.dueAt case final due?)
                      l10n.dueOn(
                        DateFormat.yMMMd(
                          Localizations.localeOf(context).toLanguageTag(),
                        ).format(due),
                      ),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
