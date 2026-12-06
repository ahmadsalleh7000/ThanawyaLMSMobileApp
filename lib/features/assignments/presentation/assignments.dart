import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../auth/presentation/session_controller.dart';
import '../../learning/presentation/lesson_sections.dart';
import '../domain/assignment.dart';

final assignmentRepositoryProvider = Provider<AssignmentRepository>(
  (ref) =>
      throw StateError('AssignmentRepository must be supplied by bootstrap.'),
);

final assignmentHubProvider = FutureProvider<List<AssignmentHubItem>>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(assignmentRepositoryProvider).hub();
});

final assignmentProvider = FutureProvider.autoDispose
    .family<Assignment, AssignmentRef>((ref, assignment) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(assignmentRepositoryProvider).show(assignment);
    });

/// Mirrors the server's upload rule (10 MB; pdf, doc, docx, txt, zip).
const _maxUploadBytes = 10 * 1024 * 1024;
const _allowedExtensions = ['pdf', 'doc', 'docx', 'txt', 'zip'];

(String, Color) assignmentStatus(BuildContext context, String status) {
  final l10n = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  final palette = AppPalette.of(context);
  return switch (status) {
    'graded' => (l10n.assignmentGraded, palette.success),
    'submitted' || 'resubmitted' => (l10n.assignmentSubmitted, scheme.primary),
    'late' => (l10n.assignmentLate, palette.streak),
    'returned' => (l10n.assignmentReturned, scheme.error),
    'overdue' => (l10n.assignmentOverdue, scheme.error),
    _ => (l10n.assignmentReady, scheme.onSurfaceVariant),
  };
}

String _date(BuildContext context, DateTime value) => DateFormat.yMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).add_jm().format(value);

/// The assignments list shown in the Exams tab.
class AssignmentsList extends ConsumerWidget {
  const AssignmentsList({super.key, required this.onOpen});
  final ValueChanged<AssignmentRef> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AsyncBody(
      value: ref.watch(assignmentHubProvider),
      onRetry: () => ref.invalidate(assignmentHubProvider),
      loading: const SkeletonList(itemHeight: 110),
      data: (items) => RefreshIndicator(
        onRefresh: () => ref.refresh(assignmentHubProvider.future),
        child: items.isEmpty
            ? ListView(
                children: [
                  const SizedBox(height: AppSpacing.xl),
                  AppStatusView(
                    title: l10n.noAssignmentsTitle,
                    message: l10n.noAssignmentsMessage,
                    icon: Icons.assignment_outlined,
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final a = item.assignment;
                  final (label, color) = assignmentStatus(context, a.status);
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppDimensions.readingMaxWidth,
                      ),
                      child: Card(
                        child: ListTile(
                          enabled: item.canOpen,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          title: Text(context.pick(a.title, a.titleEn)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                [
                                  context.pick(
                                    item.courseTitle,
                                    item.courseTitleEn,
                                  ),
                                  if (item.lessonTitle != null)
                                    context.pick(
                                      item.lessonTitle,
                                      item.lessonTitleEn,
                                    ),
                                ].join(' · '),
                              ),
                              Text(
                                [
                                  label,
                                  if (a.submission?.score case final score?)
                                    l10n.assignmentScore(_score(score)),
                                  if (a.dueAt case final due?)
                                    l10n.dueOn(_date(context, due)),
                                ].join(' · '),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => onOpen(a.ref),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

String _score(double score) => score == score.roundToDouble()
    ? '${score.round()}'
    : score.toStringAsFixed(1);

class AssignmentScreen extends ConsumerWidget {
  const AssignmentScreen({super.key, required this.assignment});
  final AssignmentRef assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.assignmentTitle)),
      body: AsyncBody(
        value: ref.watch(assignmentProvider(assignment)),
        onRetry: () => ref.invalidate(assignmentProvider(assignment)),
        data: (a) => _AssignmentBody(key: ObjectKey(a), assignment: a),
      ),
    );
  }
}

class _AssignmentBody extends ConsumerStatefulWidget {
  const _AssignmentBody({super.key, required this.assignment});
  final Assignment assignment;

  @override
  ConsumerState<_AssignmentBody> createState() => _AssignmentBodyState();
}

class _AssignmentBodyState extends ConsumerState<_AssignmentBody> {
  late final _body = TextEditingController(
    text: widget.assignment.submission?.body ?? '',
  );
  UploadFile? _file;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final l10n = AppLocalizations.of(context);
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowedExtensions,
    );
    final picked = result?.files.singleOrNull;
    if (picked?.path == null || !mounted) return;
    if (picked!.size > _maxUploadBytes) {
      setState(() => _error = l10n.fileTooLarge);
      return;
    }
    setState(() {
      _error = null;
      _file = UploadFile(path: picked.path!, name: picked.name);
    });
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final a = widget.assignment;
    if (_body.text.trim().isEmpty &&
        _file == null &&
        a.submission?.fileName == null) {
      setState(() => _error = l10n.assignmentEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(assignmentRepositoryProvider)
          .submit(a.ref, body: _body.text, file: _file);
      ref
        ..invalidate(assignmentHubProvider)
        ..invalidate(assignmentProvider(a.ref));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.assignmentSent)));
    } catch (error) {
      if (mounted) setState(() => _error = denialMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final a = widget.assignment;
    final s = a.submission;
    final (label, color) = assignmentStatus(context, a.status);
    final description = context.pick(a.description, a.descriptionEn);
    return ResponsiveContent(
      maxWidth: AppDimensions.readingMaxWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              context.pick(a.title, a.titleEn),
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            [
              label,
              if (a.dueAt case final due?) l10n.dueOn(_date(context, due)),
            ].join(' · '),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            ContentText(description),
          ],
          if (s != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.yourSubmission,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (s.submittedAt case final at?)
                      Text(
                        l10n.submittedOn(_date(context, at)),
                        style: theme.textTheme.bodySmall,
                      ),
                    if (s.fileName case final name?)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Row(
                          children: [
                            const ExcludeSemantics(
                              child: Icon(Icons.attach_file_rounded, size: 18),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(child: Text(name)),
                          ],
                        ),
                      ),
                    if (s.score case final score?) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.assignmentScore(_score(score)),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppPalette.of(context).success,
                        ),
                      ),
                    ],
                    if (s.feedback case final feedback?
                        when feedback.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.teacherFeedback,
                        style: theme.textTheme.labelLarge,
                      ),
                      ContentText(feedback),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (a.canSubmit) ...[
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _body,
              minLines: 4,
              maxLines: 12,
              maxLength: 20000,
              decoration: InputDecoration(
                labelText: l10n.yourAnswer,
                alignLabelWithHint: true,
              ),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.attach_file_rounded),
              label: Text(
                _file?.name ??
                    (s?.fileName == null ? l10n.attachFile : l10n.replaceFile),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(l10n.fileRules, style: theme.textTheme.bodySmall),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      s == null
                          ? l10n.submitAssignment
                          : l10n.resubmitAssignment,
                    ),
            ),
          ] else if (a.status == 'graded')
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(l10n.gradedLocked, style: theme.textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}
