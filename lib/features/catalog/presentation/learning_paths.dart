import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../learning/presentation/learning_providers.dart';
import '../domain/course.dart';
import 'catalog_providers.dart';
import 'course_widgets.dart';

/// Horizontal strip of grade paths above the catalog; hidden when there are
/// none or they fail to load (the plain catalog still works).
class LearningPathsStrip extends ConsumerWidget {
  const LearningPathsStrip({super.key, required this.onOpenPath});
  final ValueChanged<String> onOpenPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paths = ref.watch(learningPathsProvider).value ?? const [];
    if (paths.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.learningPaths,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: textScaler.scale(52) + 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: paths.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) => _PathChip(
              path: paths[index],
              onTap: () => onOpenPath(paths[index].id),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _PathChip extends StatelessWidget {
  const _PathChip({required this.path, required this.onTap});
  final LearningPath path;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (start, end) = AppColors.coverFor(path.id);
    return Material(
      borderRadius: BorderRadius.circular(AppDimensions.radius),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [start, end]),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.pick(path.name, path.nameEn),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.courseResults(path.courseIds.length),
                    maxLines: 1,
                    style: const TextStyle(color: Colors.white),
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

class LearningPathScreen extends ConsumerWidget {
  const LearningPathScreen({
    super.key,
    required this.pathId,
    required this.onOpenCourse,
  });
  final String pathId;
  final ValueChanged<String> onOpenCourse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final paths = ref.watch(learningPathsProvider);
    final catalog = ref.watch(catalogProvider);
    final mine = ref.watch(myCoursesProvider).value ?? const [];
    final path = paths.value?.where((p) => p.id == pathId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(path == null ? '' : context.pick(path.name, path.nameEn)),
      ),
      body: AsyncBody(
        value: paths,
        onRetry: () => ref.invalidate(learningPathsProvider),
        data: (_) {
          if (path == null) {
            return Center(
              child: AppStatusView(
                title: l10n.notFoundTitle,
                message: l10n.notFoundMessage,
                icon: Icons.route_outlined,
              ),
            );
          }
          final byId = {for (final c in catalog.value ?? <Course>[]) c.id: c};
          final progress = {for (final p in mine) p.course.id: p};
          final steps = [
            for (final id in path.courseIds)
              if (byId[id] case final course?) course,
          ];
          final theme = Theme.of(context);
          final description = context.pick(
            path.description,
            path.descriptionEn,
          );
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppDimensions.readingMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (description.isNotEmpty)
                        Text(description, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        [
                          l10n.courseResults(steps.length),
                          if (path.durationMinutes > 0)
                            formatMinutes(l10n, path.durationMinutes),
                        ].join(' · '),
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (final (index, course) in steps.indexed)
                        _Step(
                          number: index + 1,
                          course: course,
                          progress: progress[course.id],
                          isLast: index == steps.length - 1,
                          onTap: () => onOpenCourse(course.id),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.course,
    required this.progress,
    required this.isLast,
    required this.onTap,
  });
  final int number;
  final Course course;
  final CourseProgress? progress;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final done = progress?.finished ?? false;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline rail: numbered node and a connector to the next step.
          ExcludeSemantics(
            child: SizedBox(
              width: 40,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: done
                        ? AppPalette.of(context).success
                        : scheme.primaryContainer,
                    foregroundColor: done
                        ? Colors.white
                        : scheme.onPrimaryContainer,
                    child: done
                        ? const Icon(Icons.check_rounded, size: 20)
                        : Text('$number'),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(width: 2, color: scheme.outlineVariant),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Card(
                margin: EdgeInsets.zero,
                child: Semantics(
                  label: l10n.pathStep(number),
                  child: ListTile(
                    onTap: onTap,
                    title: Text(context.pick(course.title, course.titleEn)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CourseMeta(course: course),
                        if (progress case final p?) ...[
                          const SizedBox(height: AppSpacing.xs),
                          ProgressLine(value: p.fraction),
                        ],
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
