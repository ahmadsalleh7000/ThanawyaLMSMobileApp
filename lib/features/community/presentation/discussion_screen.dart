import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../learning/presentation/lesson_sections.dart';
import '../domain/community.dart';
import 'community_providers.dart';

const _maxLength = 2000; // Server rule: 2–2000 characters.

class DiscussionScreen extends ConsumerWidget {
  const DiscussionScreen({super.key, required this.target});
  final DiscussionTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(discussionProvider(target));
    final enabled = state.value?.enabled ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          target.isLesson ? l10n.lessonQuestions : l10n.courseDiscussion,
        ),
      ),
      body: AsyncBody(
        value: state,
        onRetry: () => ref.invalidate(discussionProvider(target)),
        loading: const SkeletonList(itemHeight: 100),
        data: (discussion) => RefreshIndicator(
          onRefresh: () => ref.refresh(discussionProvider(target).future),
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 400) {
                ref
                    .read(discussionProvider(target).notifier)
                    .loadMore()
                    .catchError((_) {});
              }
              return false;
            },
            child: discussion.comments.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: AppSpacing.xl),
                      AppStatusView(
                        title: l10n.noCommentsTitle,
                        message: enabled
                            ? l10n.noCommentsMessage
                            : l10n.commentsClosed,
                        icon: Icons.forum_outlined,
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount:
                        discussion.comments.length +
                        (discussion.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == discussion.comments.length) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.md),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppDimensions.readingMaxWidth,
                          ),
                          child: _Thread(
                            target: target,
                            comment: discussion.comments[index],
                            open: enabled,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
      bottomNavigationBar: enabled ? _Composer(target: target) : null,
    );
  }
}

/// Asks for text in a sheet; returns null when cancelled.
Future<String?> _askText(
  BuildContext context, {
  required String title,
  String initial = '',
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _TextSheet(title: title, initial: initial),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet({required this.title, required this.initial});
  final String title;
  final String initial;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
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
          Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 2,
            maxLines: 6,
            maxLength: _maxLength,
          ),
          ListenableBuilder(
            listenable: _text,
            builder: (context, _) => FilledButton(
              onPressed: _text.text.trim().length < 2
                  ? null
                  : () => Navigator.pop(context, _text.text.trim()),
              child: Text(l10n.send),
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends ConsumerStatefulWidget {
  const _Composer({required this.target});
  final DiscussionTarget target;

  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final content = _text.text.trim();
    if (content.length < 2) return;
    setState(() => _busy = true);
    try {
      await ref.read(discussionProvider(widget.target).notifier).post(content);
      _text.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(denialMessage(l10n, error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 4,
                maxLength: _maxLength,
                buildCounter:
                    (
                      _, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                decoration: InputDecoration(
                  hintText: widget.target.isLesson
                      ? l10n.askQuestionHint
                      : l10n.writePostHint,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton.filled(
              tooltip: l10n.send,
              onPressed: _busy ? null : _send,
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thread extends ConsumerWidget {
  const _Thread({
    required this.target,
    required this.comment,
    required this.open,
  });
  final DiscussionTarget target;
  final Comment comment;
  final bool open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CommentTile(target: target, comment: comment),
            for (final reply in comment.replies)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.lg,
                  top: AppSpacing.sm,
                ),
                child: _CommentTile(target: target, comment: reply),
              ),
            if (open && comment.canReply)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.reply_rounded),
                  label: Text(l10n.reply),
                  onPressed: () async {
                    final text = await _askText(context, title: l10n.reply);
                    if (text == null || !context.mounted) return;
                    await _guard(
                      context,
                      () => ref
                          .read(discussionProvider(target).notifier)
                          .reply(comment.id, text),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _guard(
  BuildContext context,
  Future<void> Function() action,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(denialMessage(l10n, error))));
  }
}

enum _Action { edit, delete, report }

class _CommentTile extends ConsumerWidget {
  const _CommentTile({required this.target, required this.comment});
  final DiscussionTarget target;
  final Comment comment;

  Future<void> _act(BuildContext context, WidgetRef ref, _Action action) async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(discussionProvider(target).notifier);
    switch (action) {
      case _Action.edit:
        final text = await _askText(
          context,
          title: l10n.editComment,
          initial: comment.content,
        );
        if (text == null || !context.mounted) return;
        await _guard(context, () => controller.edit(comment.id, text));
      case _Action.delete:
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.deleteCommentTitle),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.delete),
              ),
            ],
          ),
        );
        if (ok != true || !context.mounted) return;
        await _guard(context, () => controller.delete(comment.id));
      case _Action.report:
        final reason = await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(l10n.reportComment),
            children: [
              for (final reason in reportReasons)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, reason),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(_reasonLabel(l10n, reason)),
                  ),
                ),
            ],
          ),
        );
        if (reason == null || !context.mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        await _guard(context, () async {
          await controller.report(comment.id, reason);
          messenger.showSnackBar(SnackBar(content: Text(l10n.reportSent)));
        });
    }
  }

  static String _reasonLabel(AppLocalizations l10n, String reason) =>
      switch (reason) {
        'harassment' => l10n.reportHarassment,
        'inappropriate' => l10n.reportInappropriate,
        'spam' => l10n.reportSpam,
        'privacy' => l10n.reportPrivacy,
        _ => l10n.reportOther,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final staff = comment.authorRole != 'student';
    final actions = [
      if (target.isLesson && comment.canEdit) _Action.edit,
      if (target.isLesson && comment.canDelete) _Action.delete,
      if (target.isLesson && !comment.canEdit) _Action.report,
    ];
    final when = comment.createdAt == null
        ? null
        : DateFormat.yMMMd(
            Localizations.localeOf(context).toLanguageTag(),
          ).add_jm().format(comment.createdAt!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(comment.authorName, style: theme.textTheme.labelLarge),
                  if (staff)
                    Text(
                      l10n.teacherBadge,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (when != null || comment.edited)
                    Text(
                      [?when, if (comment.edited) l10n.edited].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (actions.isNotEmpty)
              PopupMenuButton<_Action>(
                tooltip: l10n.moreActions,
                onSelected: (action) => _act(context, ref, action),
                itemBuilder: (context) => [
                  for (final action in actions)
                    PopupMenuItem(
                      value: action,
                      child: Text(switch (action) {
                        _Action.edit => l10n.editComment,
                        _Action.delete => l10n.delete,
                        _Action.report => l10n.reportComment,
                      }),
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ContentText(comment.content),
      ],
    );
  }
}
