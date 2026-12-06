import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/external_link.dart';
import '../../assignments/presentation/assignments.dart';
import '../../catalog/domain/course.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../domain/learning.dart';
import 'learning_providers.dart';
import 'lesson_sections.dart';
import 'lesson_video.dart';

class LessonScreen extends ConsumerWidget {
  const LessonScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
    required this.onOpenLesson,
    required this.onOpenPractice,
    required this.onOpenAssignment,
    required this.onOpenQuestions,
  });
  final String courseId;
  final String lessonId;
  final ValueChanged<String> onOpenLesson;
  final ValueChanged<int> onOpenPractice;
  final ValueChanged<int> onOpenAssignment;
  final VoidCallback onOpenQuestions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final course = ref.watch(courseProvider(courseId));
    return AsyncBody(
      value: course,
      onRetry: () => ref.invalidate(courseProvider(courseId)),
      loading: Scaffold(appBar: AppBar(), body: const SkeletonList()),
      data: (course) {
        final lesson = course.lesson(lessonId);
        if (lesson == null || lesson.locked || !lesson.hasContent) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: AppStatusView(
                title: l10n.lessonUnavailableTitle,
                message: lesson?.locked == true
                    ? l10n.lessonLocked
                    : l10n.lessonNeedsAccess,
                icon: Icons.lock_outline_rounded,
              ),
            ),
          );
        }
        return _LessonView(
          // A new key per lesson resets player and progress state on next/prev.
          key: ValueKey(lesson.id),
          course: course,
          lesson: lesson,
          onOpenLesson: onOpenLesson,
          onOpenPractice: onOpenPractice,
          onOpenAssignment: onOpenAssignment,
          onOpenQuestions: onOpenQuestions,
        );
      },
    );
  }
}

class _LessonView extends ConsumerStatefulWidget {
  const _LessonView({
    super.key,
    required this.course,
    required this.lesson,
    required this.onOpenLesson,
    required this.onOpenPractice,
    required this.onOpenAssignment,
    required this.onOpenQuestions,
  });
  final Course course;
  final Lesson lesson;
  final ValueChanged<String> onOpenLesson;
  final ValueChanged<int> onOpenPractice;
  final ValueChanged<int> onOpenAssignment;
  final VoidCallback onOpenQuestions;

  @override
  ConsumerState<_LessonView> createState() => _LessonViewState();
}

class _LessonViewState extends ConsumerState<_LessonView> {
  late final LearningRepository _repository;
  bool _completing = false;
  bool _videoConfirmed = false;
  bool? _bookmarked; // Optimistic until the overview catches up.

  @override
  void initState() {
    super.initState();
    _repository = ref.read(learningRepositoryProvider);
    _videoConfirmed = widget.lesson.state.videoConfirmed;
    if (!widget.lesson.state.contentOpened) {
      _record(contentOpened: true);
    }
  }

  /// Progress signals are best-effort: a lost one only delays completion,
  /// and the server reports what is missing when the student completes.
  void _record({
    bool? contentOpened,
    bool? videoConfirmed,
    int? playbackSeconds,
  }) {
    _repository
        .recordProgress(
          widget.course.id,
          widget.lesson.id,
          contentOpened: contentOpened,
          videoConfirmed: videoConfirmed,
          playbackSeconds: playbackSeconds,
        )
        .ignore();
  }

  Future<void> _toggleBookmark(bool current) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _bookmarked = !current);
    try {
      await _repository.recordProgress(
        widget.course.id,
        widget.lesson.id,
        bookmarked: !current,
      );
      ref.invalidate(learningOverviewProvider);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(current ? l10n.bookmarkRemoved : l10n.bookmarkAdded),
          ),
        );
    } catch (error) {
      if (mounted) setState(() => _bookmarked = current);
      messenger.showSnackBar(
        SnackBar(content: Text(errorMessage(l10n, error))),
      );
    }
  }

  Future<void> _editNote(String current) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _NoteSheet(
        initial: current,
        onSave: (text) async {
          await _repository.recordProgress(
            widget.course.id,
            widget.lesson.id,
            note: text,
          );
          ref.invalidate(learningOverviewProvider);
        },
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).noteSaved)),
        );
    }
  }

  Future<void> _complete() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _completing = true);
    try {
      final celebration = await _repository.complete(
        widget.course.id,
        widget.lesson.id,
      );
      refreshLearning(ref, courseId: widget.course.id);
      final next = _neighbor(1);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            celebration != null ? l10n.milestoneReached : l10n.lessonDone,
          ),
          action: next == null
              ? null
              : SnackBarAction(
                  label: l10n.nextLesson,
                  onPressed: () => widget.onOpenLesson(next.id),
                ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(denialMessage(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  Future<void> _openDocument(LessonDocument document) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Signed URLs expire in minutes, so one is requested per tap.
      final url = await ref
          .read(catalogRepositoryProvider)
          .documentUrl(document.mediaId);
      if (mounted) await openExternal(context, url);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(errorMessage(l10n, error))),
      );
    }
  }

  Lesson? _neighbor(int step) {
    final lessons = widget.course.lessons;
    var index = lessons.indexWhere((l) => l.id == widget.lesson.id) + step;
    while (index >= 0 && index < lessons.length) {
      if (!lessons[index].locked && lessons[index].hasContent) {
        return lessons[index];
      }
      index += step;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lesson = widget.lesson;
    final overview = ref.watch(learningOverviewProvider).value;
    final completed =
        overview?.isCompleted(widget.course.id, lesson.id) ?? false;
    final notes =
        overview?.notesFor(widget.course.id, lesson.id) ?? const LessonNotes();
    final bookmarked = _bookmarked ?? notes.bookmarked;
    final transcript = context.isArabic || lesson.transcriptEn.isEmpty
        ? (lesson.transcript.isEmpty ? lesson.transcriptEn : lesson.transcript)
        : lesson.transcriptEn;
    final videoUri = Uri.tryParse(lesson.videoUrl ?? '');
    final previous = _neighbor(-1);
    final next = _neighbor(1);
    final unit = context.pick(lesson.unitTitle, lesson.unitTitleEn);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.pick(widget.course.title, widget.course.titleEn),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: bookmarked ? l10n.removeBookmark : l10n.addBookmark,
            isSelected: bookmarked,
            onPressed: overview == null
                ? null
                : () => _toggleBookmark(bookmarked),
            icon: const Icon(Icons.bookmark_border_rounded),
            selectedIcon: const Icon(Icons.bookmark_rounded),
          ),
          IconButton(
            tooltip: notes.note.isEmpty ? l10n.addNote : l10n.editNote,
            onPressed: overview == null ? null : () => _editNote(notes.note),
            icon: Badge(
              isLabelVisible: notes.note.isNotEmpty,
              smallSize: 8,
              child: const Icon(Icons.edit_note_rounded),
            ),
          ),
        ],
      ),
      body: ListView(
        padding:
            EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ).add(
              EdgeInsets.symmetric(
                horizontal: _sidePadding(MediaQuery.sizeOf(context).width),
              ),
            ),
        children: [
          if (videoUri != null &&
              videoUri.hasAuthority &&
              !lesson.isEmbeddedVideo)
            LessonVideo(
              url: videoUri,
              resumeAt: lesson.state.playbackSeconds,
              captions: lesson.captions,
              onWatchedSeconds: (seconds) => _record(playbackSeconds: seconds),
            )
          else if (lesson.isEmbeddedVideo)
            _ExternalVideoCard(
              confirmed: _videoConfirmed,
              needsConfirmation: lesson.rules.minimumVideoSeconds > 0,
              onWatch: () => openExternal(context, lesson.videoUrl),
              onConfirm: () {
                setState(() => _videoConfirmed = true);
                _record(videoConfirmed: true);
              },
            ),
          const SizedBox(height: AppSpacing.lg),
          if (unit.isNotEmpty)
            Text(
              unit,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          Semantics(
            header: true,
            child: Text(
              context.pick(lesson.title, lesson.titleEn),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (lesson.durationMinutes > 0)
            Text(
              l10n.minutesShort(lesson.durationMinutes),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          if (transcript.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                leading: const Icon(Icons.subject_rounded),
                title: Text(l10n.transcript),
                childrenPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final paragraph in transcript)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ContentText(paragraph),
                    ),
                ],
              ),
            ),
          ],
          if (notes.note.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              child: ListTile(
                leading: const Icon(Icons.sticky_note_2_outlined),
                title: Text(l10n.myNote),
                subtitle: Text(
                  notes.note,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  textDirection: contentDirection(notes.note),
                ),
                onTap: () => _editNote(notes.note),
              ),
            ),
          ],
          for (final section in lesson.sections) ...[
            const SizedBox(height: AppSpacing.lg),
            LessonSectionView(section: section),
          ],
          if (lesson.documents.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              header: true,
              child: Text(l10n.lessonFiles, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Column(
                children: [
                  for (final document in lesson.documents)
                    ListTile(
                      leading: const Icon(Icons.picture_as_pdf_outlined),
                      title: Text(document.name),
                      trailing: const Icon(Icons.open_in_new_rounded),
                      onTap: () => _openDocument(document),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: ListTile(
              leading: const Icon(Icons.forum_outlined),
              title: Text(l10n.discussionTile),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: widget.onOpenQuestions,
            ),
          ),
          if (lesson.practices.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              header: true,
              child: Text(
                l10n.practiceTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Column(
                children: [
                  for (final practice in lesson.practices)
                    ListTile(
                      leading: Icon(
                        practice.passed
                            ? Icons.check_circle_rounded
                            : Icons.quiz_outlined,
                        color: practice.passed
                            ? AppPalette.of(context).success
                            : null,
                      ),
                      title: Text(
                        context.pick(practice.title, practice.titleEn),
                      ),
                      subtitle: Text(
                        [
                          l10n.questionCount(practice.questionCount),
                          if (practice.bestScore case final best?)
                            l10n.bestScore(best.round()),
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => widget.onOpenPractice(practice.id),
                    ),
                ],
              ),
            ),
          ],
          if (lesson.assignments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              header: true,
              child: Text(
                l10n.assignmentsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: Column(
                children: [
                  for (final a in lesson.assignments)
                    ListTile(
                      leading: const Icon(Icons.assignment_outlined),
                      title: Text(context.pick(a.title, a.titleEn)),
                      subtitle: Text(assignmentStatus(context, a.status).$1),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => widget.onOpenAssignment(a.id),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              IconButton.outlined(
                tooltip: l10n.previousLesson,
                onPressed: previous == null
                    ? null
                    : () => widget.onOpenLesson(previous.id),
                // Directional icons flip automatically in RTL.
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: completed
                    ? FilledButton.tonalIcon(
                        onPressed: next == null
                            ? null
                            : () => widget.onOpenLesson(next.id),
                        icon: const Icon(Icons.check_circle_rounded),
                        label: Text(
                          next == null ? l10n.lessonCompleted : l10n.nextLesson,
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: _completing ? null : _complete,
                        icon: _completing
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.task_alt_rounded),
                        label: Text(l10n.markComplete),
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.outlined(
                tooltip: l10n.nextLesson,
                onPressed: next == null
                    ? null
                    : () => widget.onOpenLesson(next.id),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Centers a readable column on tablets without a nested constraint widget.
  static double _sidePadding(double width) {
    final extra =
        (width - AppDimensions.readingMaxWidth - 2 * AppSpacing.md) / 2;
    return extra > 0 ? extra : 0;
  }
}

class _ExternalVideoCard extends StatelessWidget {
  const _ExternalVideoCard({
    required this.confirmed,
    required this.needsConfirmation,
    required this.onWatch,
    required this.onConfirm,
  });
  final bool confirmed;
  final bool needsConfirmation;
  final VoidCallback onWatch;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [palette.heroStart, palette.heroEnd]),
        borderRadius: BorderRadius.circular(AppDimensions.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(
            child: Icon(
              Icons.smart_display_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.externalVideo,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.ink,
                ),
                onPressed: onWatch,
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(l10n.watchVideo),
              ),
              if (needsConfirmation)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70),
                  ),
                  onPressed: confirmed ? null : onConfirm,
                  icon: Icon(
                    confirmed ? Icons.check_rounded : Icons.visibility_outlined,
                  ),
                  label: Text(
                    confirmed ? l10n.videoConfirmed : l10n.confirmWatched,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.initial, required this.onSave});
  final String initial;
  final Future<void> Function(String text) onSave;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final _text = TextEditingController(text: widget.initial);
  bool _saving = false;
  Object? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_text.text);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.myNote,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ValueListenableBuilder(
            valueListenable: _text,
            builder: (context, value, _) => TextField(
              controller: _text,
              autofocus: true,
              enabled: !_saving,
              minLines: 4,
              maxLines: 10,
              maxLength: 10000, // Mirrors the workspace validation.
              textDirection: value.text.isEmpty
                  ? null
                  : contentDirection(value.text),
              decoration: InputDecoration(
                hintText: l10n.noteHint,
                errorText: _error == null ? null : errorMessage(l10n, _error!),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.saveNote),
          ),
        ],
      ),
    );
  }
}
