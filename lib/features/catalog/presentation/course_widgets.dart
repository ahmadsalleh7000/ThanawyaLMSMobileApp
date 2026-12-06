import 'package:flutter/material.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/course.dart';

/// Course artwork, or a stable gradient with a subject glyph when absent.
class CourseCover extends StatelessWidget {
  const CourseCover({super.key, required this.course, this.height});
  final Course course;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final (start, end) = AppColors.coverFor(course.id);
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [start, end],
        ),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -18,
            bottom: -24,
            child: Icon(
              Icons.auto_stories_rounded,
              size: 132,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          // Bottom-start: clear of app-bar buttons and card badges.
          PositionedDirectional(
            start: AppSpacing.md,
            bottom: AppSpacing.md,
            child: Icon(
              _glyph(course.category),
              size: 32,
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
        ],
      ),
    );
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: course.imageUrl == null
            ? fallback
            : LayoutBuilder(
                builder: (context, constraints) => Image.network(
                  course.imageUrl!,
                  fit: BoxFit.cover,
                  // Decode at display size, not source size: big memory win.
                  cacheWidth: constraints.maxWidth.isFinite
                      ? (constraints.maxWidth *
                                MediaQuery.devicePixelRatioOf(context))
                            .round()
                      : null,
                  errorBuilder: (_, _, _) => fallback,
                  frameBuilder: (_, child, frame, sync) =>
                      sync || frame != null ? child : fallback,
                ),
              ),
      ),
    );
  }

  static IconData _glyph(String? category) {
    final value = (category ?? '').toLowerCase();
    if (value.contains('program') || value.contains('برمج')) {
      return Icons.code_rounded;
    }
    if (value.contains('math') || value.contains('رياض')) {
      return Icons.functions_rounded;
    }
    if (value.contains('science') || value.contains('علوم')) {
      return Icons.science_outlined;
    }
    return Icons.menu_book_rounded;
  }
}

class CourseCard extends StatelessWidget {
  const CourseCard({
    super.key,
    required this.course,
    required this.onTap,
    this.enrolled = false,
    this.progress,
  });
  final Course course;
  final VoidCallback onTap;
  final bool enrolled;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final summary = context.pick(course.summary, course.summaryEn);
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                CourseCover(course: course, height: AppDimensions.coverHeight),
                PositionedDirectional(
                  top: AppSpacing.sm,
                  end: AppSpacing.sm,
                  child: Row(
                    children: [
                      if (enrolled)
                        _Badge(
                          label: l10n.enrolledBadge,
                          icon: Icons.check_rounded,
                        )
                      else if (course.isFree)
                        _Badge(label: l10n.freeBadge),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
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
                  if (summary.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  CourseMeta(course: course),
                  if (progress != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    ProgressLine(value: progress!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.icon});
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: AppColors.success),
            const SizedBox(width: 2),
          ],
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Lessons · duration · level, as one readable line for screen readers.
class CourseMeta extends StatelessWidget {
  const CourseMeta({super.key, required this.course, this.color});
  final Course course;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final parts = <(IconData, String)>[
      if (course.lessons.isNotEmpty)
        (Icons.play_lesson_outlined, l10n.lessonCount(course.lessons.length)),
      if (course.durationMinutes > 0)
        (Icons.schedule_rounded, formatMinutes(l10n, course.durationMinutes)),
      if (course.level case final level?)
        (Icons.signal_cellular_alt_rounded, level),
    ];
    return Semantics(
      label: parts.map((part) => part.$2).join(', '),
      child: ExcludeSemantics(
        child: Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            for (final (icon, text) in parts)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: style?.color),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(child: Text(text, style: style)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String formatMinutes(AppLocalizations l10n, int minutes) => minutes < 60
    ? l10n.minutesShort(minutes)
    : minutes % 60 == 0
    ? l10n.hoursShort(minutes ~/ 60)
    : l10n.hoursMinutesShort(minutes ~/ 60, minutes % 60);

class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final percent = (value * 100).round();
    return Semantics(
      label: l10n.progressPercent(percent),
      child: ExcludeSemantics(
        child: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(value: value, minHeight: 8),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('$percent%', style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}

/// Circular progress with a centered percentage, for course headers.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 56,
    this.color,
  });
  final double value;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final percent = (value * 100).round();
    return Semantics(
      label: AppLocalizations.of(context).progressPercent(percent),
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 5,
                  color: color,
                  backgroundColor: (color ?? Colors.white).withValues(
                    alpha: 0.2,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
