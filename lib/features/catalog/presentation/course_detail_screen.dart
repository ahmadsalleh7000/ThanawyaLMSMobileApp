import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_body.dart';
import '../../learning/presentation/learning_providers.dart';
import '../../assessments/presentation/assessment_providers.dart';
import '../../certificates/presentation/certificates.dart';
import '../../community/presentation/reviews_screen.dart';
import '../domain/course.dart';
import 'catalog_providers.dart';
import 'course_widgets.dart';

class CourseDetailScreen extends ConsumerWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
    required this.onOpenLesson,
    this.onOpenCertificates,
    this.onOpenExam,
    this.onOpenDiscussion,
    this.onOpenReviews,
  });
  final String courseId;
  final void Function(String lessonId) onOpenLesson;
  final VoidCallback? onOpenCertificates;
  final VoidCallback? onOpenExam;
  final VoidCallback? onOpenDiscussion;
  final VoidCallback? onOpenReviews;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(courseProvider(courseId));
    return Scaffold(
      // The loaded view brings its own collapsing app bar.
      appBar: course.hasValue ? null : AppBar(),
      body: AsyncBody(
        value: course,
        onRetry: () => ref.invalidate(courseProvider(courseId)),
        loading: const _DetailSkeleton(),
        data: (course) => _CourseDetail(
          course: course,
          onOpenLesson: onOpenLesson,
          onOpenCertificates: onOpenCertificates,
          onOpenExam: onOpenExam,
          onOpenDiscussion: onOpenDiscussion,
          onOpenReviews: onOpenReviews,
        ),
      ),
    );
  }
}

class _CourseDetail extends ConsumerStatefulWidget {
  const _CourseDetail({
    required this.course,
    required this.onOpenLesson,
    this.onOpenCertificates,
    this.onOpenExam,
    this.onOpenDiscussion,
    this.onOpenReviews,
  });
  final Course course;
  final void Function(String lessonId) onOpenLesson;
  final VoidCallback? onOpenCertificates;
  final VoidCallback? onOpenExam;
  final VoidCallback? onOpenDiscussion;
  final VoidCallback? onOpenReviews;

  @override
  ConsumerState<_CourseDetail> createState() => _CourseDetailState();
}

class _CourseDetailState extends ConsumerState<_CourseDetail> {
  bool _enrolling = false;

  Future<void> _enroll() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _enrolling = true);
    try {
      await ref.read(catalogRepositoryProvider).enroll(widget.course.id);
      ref.invalidate(catalogProvider);
      refreshLearning(ref, courseId: widget.course.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.enrolledSuccess)));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(denialMessage(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _enrolling = false);
    }
  }

  void _openLesson(Lesson lesson) {
    final l10n = AppLocalizations.of(context);
    if (lesson.locked || !lesson.hasContent) {
      // Replace, don't queue: the answer to this tap must show now.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              lesson.locked ? l10n.lessonLocked : l10n.lessonNeedsAccess,
            ),
          ),
        );
      return;
    }
    widget.onOpenLesson(lesson.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final course = widget.course;
    final overview = ref.watch(learningOverviewProvider).value;
    final enrolled = overview?.enrolledIds.contains(course.id) ?? false;
    final progress = CourseProgress(
      course,
      overview?.completedIn(course.id) ?? const {},
    );
    final description = context.pick(
      course.description ?? course.summary,
      course.descriptionEn ?? course.summaryEn,
    );
    final instructor = context.pick(course.instructor, course.instructorEn);
    final numbers = {
      for (var i = 0; i < course.lessons.length; i++)
        course.lessons[i].id: i + 1,
    };

    return RefreshIndicator(
      onRefresh: () {
        ref.invalidate(learningOverviewProvider);
        return ref.refresh(courseProvider(course.id).future);
      },
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 200,
            foregroundColor: Colors.white,
            backgroundColor: AppColors.coverFor(course.id).$1,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CourseCover(course: course),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x66000000),
                          Color(0x00000000),
                          Color(0x99000000),
                        ],
                      ),
                    ),
                  ),
                  if (enrolled)
                    PositionedDirectional(
                      end: AppSpacing.md,
                      bottom: AppSpacing.md,
                      child: ProgressRing(
                        value: progress.fraction,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppDimensions.readingMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          context.pick(course.title, course.titleEn),
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      if (instructor.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.byInstructor(instructor),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      CourseMeta(course: course),
                      const SizedBox(height: AppSpacing.lg),
                      _PrimaryAction(
                        enrolled: enrolled,
                        course: course,
                        progress: progress,
                        busy: _enrolling,
                        onEnroll: _enroll,
                        onOpenLesson: _openLesson,
                      ),
                      if (ref.watch(courseCertificateProvider(course.id)) !=
                          null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Card(
                          child: ListTile(
                            leading: Icon(
                              Icons.workspace_premium_rounded,
                              color: AppPalette.of(context).streak,
                            ),
                            title: Text(l10n.certificateEarned),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: widget.onOpenCertificates,
                          ),
                        ),
                      ],
                      if (ref.watch(courseExamProvider(course.id))
                          case final exam?) ...[
                        const SizedBox(height: AppSpacing.md),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.quiz_outlined),
                            title: Text(l10n.courseExam),
                            subtitle: Text(
                              [
                                l10n.questionCount(exam.questionCount),
                                if (exam.bestScore case final best?)
                                  l10n.bestScore(best.round()),
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: widget.onOpenExam,
                          ),
                        ),
                      ],
                      if (enrolled && widget.onOpenDiscussion != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.forum_outlined),
                            title: Text(l10n.courseDiscussion),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: widget.onOpenDiscussion,
                          ),
                        ),
                      ],
                      if (widget.onOpenReviews case final open?) ...[
                        const SizedBox(height: AppSpacing.md),
                        ReviewsTile(courseId: course.id, onOpen: open),
                      ],
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.aboutCourse,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(description, style: theme.textTheme.bodyLarge),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.curriculum,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          for (final unit in course.units) ...[
            if (unit.title != null || unit.titleEn != null)
              SliverToBoxAdapter(
                child: _Constrained(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.pick(unit.title, unit.titleEn),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: unit.lessons.length,
              itemBuilder: (context, index) {
                final lesson = unit.lessons[index];
                return _Constrained(
                  child: _LessonTile(
                    number: numbers[lesson.id]!,
                    lesson: lesson,
                    completed: progress.completed.contains(lesson.id),
                    showPreview: !enrolled && lesson.preview,
                    onTap: () => _openLesson(lesson),
                  ),
                );
              },
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
        ],
      ),
    );
  }
}

class _Constrained extends StatelessWidget {
  const _Constrained({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppDimensions.readingMaxWidth,
      ),
      child: child,
    ),
  );
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.enrolled,
    required this.course,
    required this.progress,
    required this.busy,
    required this.onEnroll,
    required this.onOpenLesson,
  });
  final bool enrolled;
  final Course course;
  final CourseProgress progress;
  final bool busy;
  final VoidCallback onEnroll;
  final ValueChanged<Lesson> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (enrolled) {
      final next = progress.nextLesson ?? course.lessons.firstOrNull;
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: next == null ? null : () => onOpenLesson(next),
          icon: Icon(
            progress.finished ? Icons.replay_rounded : Icons.play_arrow_rounded,
          ),
          label: Text(
            progress.finished
                ? l10n.reviewCourse
                : progress.completed.isEmpty
                ? l10n.startLearning
                : l10n.continueLearning,
          ),
        ),
      );
    }
    if (course.isFree) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: busy ? null : onEnroll,
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_rounded),
          label: Text(l10n.enrollFree),
        ),
      );
    }
    // Paid access comes from subscriptions handled on the website.
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDimensions.radius),
      ),
      child: Row(
        children: [
          Icon(Icons.workspace_premium_outlined, color: scheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(l10n.subscriptionRequired)),
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.number,
    required this.lesson,
    required this.completed,
    required this.showPreview,
    required this.onTap,
  });
  final int number;
  final Lesson lesson;
  final bool completed;
  final bool showPreview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final success = AppPalette.of(context).success;
    final status = completed
        ? l10n.lessonCompleted
        : lesson.locked
        ? l10n.lessonLockedShort
        : null;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      minVerticalPadding: AppSpacing.sm,
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: completed
            ? success.withValues(alpha: 0.15)
            : scheme.primary.withValues(alpha: 0.1),
        foregroundColor: completed ? success : scheme.primary,
        child: completed
            ? const Icon(Icons.check_rounded)
            : lesson.locked
            ? const Icon(Icons.lock_outline_rounded, size: 20)
            : Text(
                '$number',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
      ),
      title: Text(context.pick(lesson.title, lesson.titleEn)),
      subtitle: Text(
        [
          if (lesson.durationMinutes > 0)
            l10n.minutesShort(lesson.durationMinutes),
          ?status,
        ].join(' · '),
      ),
      trailing: showPreview
          ? Chip(
              label: Text(l10n.previewBadge),
              visualDensity: VisualDensity.compact,
            )
          : const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).loading,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        SkeletonBox(height: 200, radius: 0),
        Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(height: 28, width: 260),
              SizedBox(height: AppSpacing.md),
              SkeletonBox(height: 16, width: 180),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 48),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 64),
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(height: 64),
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(height: 64),
            ],
          ),
        ),
      ],
    ),
  );
}
