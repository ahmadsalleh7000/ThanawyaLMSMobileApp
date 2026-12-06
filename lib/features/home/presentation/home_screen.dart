import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../catalog/presentation/course_widgets.dart';
import '../../learning/domain/learning.dart';
import '../../learning/presentation/learning_providers.dart';

/// Student dashboard: momentum first, then one tap back into learning.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onOpenCourse,
    required this.onOpenLesson,
    required this.onBrowse,
    required this.onOpenPlan,
  });
  final ValueChanged<String> onOpenCourse;
  final void Function(String courseId, String lessonId) onOpenLesson;
  final VoidCallback onBrowse;
  final VoidCallback onOpenPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(sessionControllerProvider).value;
    final summary = ref.watch(learningSummaryProvider);
    final courses = ref.watch(myCoursesProvider);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () {
          ref
            ..invalidate(catalogProvider)
            ..invalidate(learningOverviewProvider);
          return ref.refresh(learningSummaryProvider.future);
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= AppDimensions.expandedBreakpoint;
            final gutter =
                constraints.maxWidth >= AppDimensions.tabletBreakpoint
                ? AppSpacing.xl
                : AppSpacing.md;
            final stats = summary.value;
            final activity = stats == null
                ? null
                : _ActivityCard(summary: stats);
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _Hero(
                    name: user?.name ?? '',
                    summary: stats,
                    gutter: gutter,
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    AppSpacing.lg,
                    gutter,
                    AppSpacing.xl,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppDimensions.contentMaxWidth,
                        ),
                        child: Flex(
                          direction: wide ? Axis.horizontal : Axis.vertical,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _wrap(
                              wide,
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      l10n.continueLearningTitle,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  AsyncBody(
                                    value: courses,
                                    onRetry: () => ref
                                      ..invalidate(catalogProvider)
                                      ..invalidate(learningOverviewProvider),
                                    loading: const Column(
                                      children: [
                                        SkeletonBox(
                                          height: 120,
                                          radius: AppDimensions.radius,
                                        ),
                                        SizedBox(height: AppSpacing.md),
                                        SkeletonBox(
                                          height: 120,
                                          radius: AppDimensions.radius,
                                        ),
                                      ],
                                    ),
                                    data: (items) => items.isEmpty
                                        ? Card(
                                            child: Padding(
                                              padding: const EdgeInsets.all(
                                                AppSpacing.lg,
                                              ),
                                              child: AppStatusView(
                                                title: l10n.noEnrollmentsTitle,
                                                message:
                                                    l10n.noEnrollmentsMessage,
                                                icon: Icons.explore_outlined,
                                                action: FilledButton(
                                                  onPressed: onBrowse,
                                                  child: Text(
                                                    l10n.browseCourses,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : Column(
                                            children: [
                                              for (final item in items) ...[
                                                _ContinueCard(
                                                  progress: item,
                                                  onOpenCourse: () =>
                                                      onOpenCourse(
                                                        item.course.id,
                                                      ),
                                                  onResume:
                                                      item.nextLesson == null
                                                      ? null
                                                      : () => onOpenLesson(
                                                          item.course.id,
                                                          item.nextLesson!.id,
                                                        ),
                                                ),
                                                const SizedBox(
                                                  height: AppSpacing.md,
                                                ),
                                              ],
                                            ],
                                          ),
                                  ),
                                  Card(
                                    child: ListTile(
                                      leading: const Icon(
                                        Icons.event_note_rounded,
                                      ),
                                      title: Text(l10n.myPlan),
                                      subtitle: Text(l10n.myPlanSubtitle),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                      ),
                                      onTap: onOpenPlan,
                                    ),
                                  ),
                                  _SavedLessons(onOpenLesson: onOpenLesson),
                                ],
                              ),
                            ),
                            if (wide)
                              const SizedBox(width: AppSpacing.lg)
                            else
                              const SizedBox(height: AppSpacing.md),
                            _wrap(
                              wide,
                              flex: 2,
                              child: activity ?? const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Widget _wrap(bool wide, {required int flex, required Widget child}) =>
      wide ? Expanded(flex: flex, child: child) : child;
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.name,
    required this.summary,
    required this.gutter,
  });
  final String name;
  final LearningSummary? summary;
  final double gutter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? l10n.goodMorning
        : hour < 18
        ? l10n.goodAfternoon
        : l10n.goodEvening;
    final firstName = name.trim().split(RegExp(r'\s+')).first;
    final s = summary;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [palette.heroStart, palette.heroEnd],
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppDimensions.radiusLarge),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            gutter,
            AppSpacing.lg,
            gutter,
            AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              // Full width so the hero lines up with the content column.
              constraints: const BoxConstraints(
                minWidth: AppDimensions.contentMaxWidth,
                maxWidth: AppDimensions.contentMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      firstName.isEmpty
                          ? greeting
                          : l10n.greetingWithName(greeting, firstName),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.homeSubtitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _StatPill(
                        icon: Icons.local_fire_department_rounded,
                        iconColor:
                            AppColors.darkAmber, // Hero is dark in both themes.
                        label: l10n.streakDays(s?.currentStreak ?? 0),
                      ),
                      _StatPill(
                        icon: Icons.task_alt_rounded,
                        label: l10n.lessonsDone(s?.completedLessons ?? 0),
                      ),
                      _StatPill(
                        icon: Icons.schedule_rounded,
                        label: formatMinutes(l10n, s?.studyMinutes ?? 0),
                      ),
                      if ((s?.certificateCount ?? 0) > 0)
                        _StatPill(
                          icon: Icons.workspace_premium_rounded,
                          label: l10n.certificates(s!.certificateCount),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.label, this.iconColor});
  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 18, color: iconColor ?? Colors.white),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    required this.progress,
    required this.onOpenCourse,
    required this.onResume,
  });
  final CourseProgress progress;
  final VoidCallback onOpenCourse;
  final VoidCallback? onResume;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final course = progress.course;
    final next = progress.nextLesson;
    return Card(
      child: InkWell(
        onTap: onOpenCourse,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 88,
              height: 120,
              child: CourseCover(course: course),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.pick(course.title, course.titleEn),
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      progress.finished
                          ? l10n.courseFinished
                          : next == null
                          ? l10n.lessonsProgress(
                              progress.completed.length,
                              progress.total,
                            )
                          : l10n.upNext(context.pick(next.title, next.titleEn)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ProgressLine(value: progress.fraction),
                    if (onResume != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton.tonalIcon(
                          onPressed: onResume,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(l10n.resume),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Seven-day bar chart. Screen readers get one sentence instead of bars.
class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.summary});
  final LearningSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final days = summary.weeklyActivity;
    final peak = days.fold<int>(
      1,
      (max, day) => day.completedLessons > max ? day.completedLessons : max,
    );
    final weekTotal = days.fold<int>(
      0,
      (sum, day) => sum + day.completedLessons,
    );
    final locale = Localizations.localeOf(context).toLanguageTag();
    final duration = AppMotion.of(context, AppMotion.medium);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.thisWeek, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.weeklySummary(
                weekTotal,
                formatMinutes(l10n, summary.weeklyMinutes),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ExcludeSemantics(
              child: SizedBox(
                // Bars + two scaled label lines, so large text never clips.
                height: 86 + MediaQuery.textScalerOf(context).scale(36),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final day in days)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (day.completedLessons > 0)
                              Text(
                                '${day.completedLessons}',
                                style: theme.textTheme.labelSmall,
                              ),
                            const SizedBox(height: 2),
                            TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0,
                                end: day.completedLessons / peak,
                              ),
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              builder: (context, value, _) => Container(
                                width: 18,
                                height: 6 + 74 * value,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: day.completedLessons > 0
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurface.withValues(
                                          alpha: 0.1,
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            // Arabic weekday names are long; shrink to fit the column.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                DateFormat.E(locale).format(day.date),
                                style: theme.textTheme.labelSmall,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedLessons extends ConsumerWidget {
  const _SavedLessons({required this.onOpenLesson});
  final void Function(String courseId, String lessonId) onOpenLesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedLessonsProvider);
    if (saved.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          header: true,
          child: Text(
            l10n.savedLessons,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: Column(
            children: [
              for (final (index, (course, lesson)) in saved.indexed) ...[
                if (index > 0) const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.bookmark_rounded),
                  title: Text(context.pick(lesson.title, lesson.titleEn)),
                  subtitle: Text(context.pick(course.title, course.titleEn)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => onOpenLesson(course.id, lesson.id),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
