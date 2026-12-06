import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/external_link.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/presentation/course_widgets.dart';
import '../domain/planning.dart';

final planningRepositoryProvider = Provider<PlanningRepository>(
  (ref) =>
      throw StateError('PlanningRepository must be supplied by bootstrap.'),
);

final planProvider = FutureProvider.autoDispose<Plan>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(planningRepositoryProvider).plan();
});

class PlanScreen extends ConsumerWidget {
  const PlanScreen({
    super.key,
    required this.onOpenLesson,
    required this.onOpenCourse,
    required this.onOpenAssessments,
  });
  final void Function(String courseId, String lessonId) onOpenLesson;
  final ValueChanged<String> onOpenCourse;
  final VoidCallback onOpenAssessments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myPlan)),
      body: AsyncBody(
        value: ref.watch(planProvider),
        onRetry: () => ref.invalidate(planProvider),
        data: (plan) => RefreshIndicator(
          onRefresh: () => ref.refresh(planProvider.future),
          child: ResponsiveContent(
            maxWidth: AppDimensions.readingMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WeeklyGoal(plan: plan),
                _Section(
                  title: l10n.todayTasks,
                  empty: l10n.todayTasksEmpty,
                  children: [
                    for (final t in plan.tasks)
                      ListTile(
                        leading: const Icon(Icons.play_circle_outline_rounded),
                        title: Text(context.pick(t.title, t.titleEn)),
                        subtitle: Text(
                          [
                            context.pick(t.course, t.courseEn),
                            if (t.durationMinutes > 0)
                              formatMinutes(l10n, t.durationMinutes),
                          ].where((s) => s.isNotEmpty).join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => onOpenLesson(t.courseId, t.lessonId),
                      ),
                  ],
                ),
                _Section(
                  title: l10n.upcoming,
                  empty: l10n.upcomingEmpty,
                  children: [
                    for (final e in plan.events)
                      _EventTile(
                        event: e,
                        onOpenAssessments: onOpenAssessments,
                      ),
                  ],
                ),
                if (plan.weakTopics.isNotEmpty)
                  _Section(
                    title: l10n.weakTopics,
                    subtitle: l10n.weakTopicsHint,
                    children: [
                      for (final w in plan.weakTopics)
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.errorContainer,
                            child: Text(
                              '${w.score}%',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                          title: Text(context.pick(w.topicAr, w.topic)),
                          subtitle: Text(
                            '${context.pick(w.course, w.courseEn)} · ${l10n.mistakes(w.incorrect)}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => onOpenCourse(w.courseId),
                        ),
                    ],
                  ),
                _Goals(goals: plan.goals),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.children,
    this.subtitle,
    this.empty,
    this.action,
  });
  final String title;
  final String? subtitle;
  final String? empty;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
              ),
              ?action,
            ],
          ),
          if (subtitle != null)
            Text(subtitle!, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          if (children.isEmpty && empty != null)
            Text(empty!, style: theme.textTheme.bodyMedium)
          else if (children.isNotEmpty)
            Card(child: Column(children: children)),
        ],
      ),
    );
  }
}

class _WeeklyGoal extends StatelessWidget {
  const _WeeklyGoal({required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final value = plan.weeklyTargetMinutes == 0
        ? 0.0
        : (plan.weeklyDoneMinutes / plan.weeklyTargetMinutes).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            ProgressRing(
              value: value,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.weeklyGoal, style: theme.textTheme.titleMedium),
                  Text(
                    l10n.weeklyGoalProgress(
                      formatMinutes(l10n, plan.weeklyDoneMinutes),
                      formatMinutes(l10n, plan.weeklyTargetMinutes),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event, required this.onOpenAssessments});
  final CalendarEvent event;
  final VoidCallback onOpenAssessments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = event;
    final (IconData icon, String kind) = switch (e.type) {
      'live_session' =>
        e.isRecording
            ? (Icons.ondemand_video_rounded, l10n.eventRecording)
            : (Icons.videocam_outlined, l10n.eventLive),
      'assignment' => (Icons.assignment_outlined, l10n.eventAssignmentDue),
      'assessment' => (Icons.quiz_outlined, l10n.eventExamDue),
      'lesson' => (Icons.lock_open_rounded, l10n.eventLessonOpens),
      _ => (Icons.campaign_outlined, l10n.eventAnnouncement),
    };
    final when = DateFormat.MMMEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_jm().format(e.date);
    final course = context.pick(e.course, e.courseEn);
    final VoidCallback? onTap = switch (e.type) {
      'live_session' when e.url != null => () => openExternal(context, e.url),
      'assignment' || 'assessment' => onOpenAssessments,
      _ => null,
    };
    return ListTile(
      leading: Icon(icon),
      title: Text(context.pick(e.title, e.titleEn)),
      subtitle: Text([kind, when, if (course.isNotEmpty) course].join(' · ')),
      trailing: onTap == null
          ? null
          : Icon(
              e.type == 'live_session'
                  ? Icons.open_in_new_rounded
                  : Icons.chevron_right_rounded,
            ),
      onTap: onTap,
    );
  }
}

class _Goals extends ConsumerStatefulWidget {
  const _Goals({required this.goals});
  final List<Goal> goals;

  @override
  ConsumerState<_Goals> createState() => _GoalsState();
}

class _GoalsState extends ConsumerState<_Goals> {
  late List<Goal> _goals = widget.goals;
  bool _busy = false;

  /// Optimistic: show the change now, roll back if the server refuses.
  Future<void> _save(List<Goal> next) async {
    final l10n = AppLocalizations.of(context);
    final previous = _goals;
    setState(() {
      _goals = next;
      _busy = true;
    });
    try {
      final saved = await ref.read(planningRepositoryProvider).saveGoals(next);
      if (mounted) setState(() => _goals = saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _goals = previous);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(denialMessage(l10n, error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    final goal = await showDialog<Goal>(
      context: context,
      builder: (_) => const _GoalDialog(),
    );
    if (goal != null) await _save([..._goals, goal]);
  }

  String _unit(AppLocalizations l10n, String category) => switch (category) {
    'courses' => l10n.goalCourses,
    'hours' => l10n.goalHours,
    'days' => l10n.goalDays,
    _ => l10n.goalLessons,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Section(
      title: l10n.myGoals,
      empty: l10n.goalsEmpty,
      action: _goals.length >= maxGoals
          ? null
          : TextButton.icon(
              onPressed: _busy ? null : _add,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addGoal),
            ),
      children: [
        for (final g in _goals)
          ListTile(
            title: Text(
              g.title?.isNotEmpty == true ? g.title! : _unit(l10n, g.category),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${g.current} / ${g.target} · ${_unit(l10n, g.category)}'),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(value: g.current / g.target),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.goalProgressUp,
                  onPressed: _busy || g.current >= g.target
                      ? null
                      : () => _save([
                          for (final x in _goals)
                            x.id == g.id
                                ? x.copyWith(current: x.current + 1)
                                : x,
                        ]),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                IconButton(
                  tooltip: l10n.deleteGoal,
                  onPressed: _busy
                      ? null
                      : () => _save(_goals.where((x) => x.id != g.id).toList()),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog();

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  final _title = TextEditingController();
  String _category = 'lessons';
  int _target = 5;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.addGoal),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _title,
              maxLength: 120,
              decoration: InputDecoration(labelText: l10n.goalTitle),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: _category,
              decoration: InputDecoration(labelText: l10n.goalUnit),
              items: [
                for (final c in goalCategories)
                  DropdownMenuItem(
                    value: c,
                    child: Text(switch (c) {
                      'courses' => l10n.goalCourses,
                      'hours' => l10n.goalHours,
                      'days' => l10n.goalDays,
                      _ => l10n.goalLessons,
                    }),
                  ),
              ],
              onChanged: (value) => setState(() => _category = value!),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.goalTarget(_target)),
            Slider(
              value: _target.toDouble(),
              min: 1,
              max: 100,
              divisions: 99,
              label: '$_target',
              onChanged: (v) => setState(() => _target = v.round()),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            Goal(
              id: 'm${DateTime.now().microsecondsSinceEpoch}',
              title: _title.text.trim().isEmpty ? null : _title.text.trim(),
              category: _category,
              target: _target,
            ),
          ),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
