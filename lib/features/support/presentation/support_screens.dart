import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/support.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => throw StateError('SupportRepository must be supplied by bootstrap.'),
);

final notificationSettingsRepositoryProvider =
    Provider<NotificationSettingsRepository>(
      (ref) => throw StateError(
        'NotificationSettingsRepository must be supplied by bootstrap.',
      ),
    );

final ticketsProvider = FutureProvider.autoDispose<List<Ticket>>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(supportRepositoryProvider).tickets();
});

final ticketProvider = FutureProvider.autoDispose
    .family<(Ticket, List<TicketMessage>), String>((ref, id) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(supportRepositoryProvider).ticket(id);
    });

final notificationSettingsProvider =
    FutureProvider.autoDispose<NotificationSettings>((ref) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(notificationSettingsRepositoryProvider).load();
    });

String _date(BuildContext context, DateTime value) => DateFormat.yMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).add_jm().format(value);

String _status(AppLocalizations l10n, String status) => switch (status) {
  'closed' => l10n.ticketClosed,
  'resolved' => l10n.ticketResolved,
  'pending' || 'waiting' => l10n.ticketWaiting,
  _ => l10n.ticketOpen,
};

String _categoryLabel(AppLocalizations l10n, String category) =>
    switch (category) {
      'technical' => l10n.categoryTechnical,
      'payment' => l10n.categoryPayment,
      'course' => l10n.categoryCourse,
      'account' => l10n.categoryAccount,
      _ => l10n.categoryOther,
    };

/// Picks one image within the server's limit; null if cancelled or too big.
Future<TicketImage?> _pickImage(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
  );
  final file = result?.files.singleOrNull;
  if (file?.path == null) return null;
  if (file!.size > 5 * 1024 * 1024) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.imageTooLarge)));
    return null;
  }
  return TicketImage(path: file.path!, name: file.name);
}

class SupportScreen extends ConsumerWidget {
  const SupportScreen({
    super.key,
    required this.onOpen,
    required this.onCreate,
  });
  final ValueChanged<String> onOpen;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.supportTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onCreate,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.newTicket),
      ),
      body: AsyncBody(
        value: ref.watch(ticketsProvider),
        onRetry: () => ref.invalidate(ticketsProvider),
        data: (tickets) => RefreshIndicator(
          onRefresh: () => ref.refresh(ticketsProvider.future),
          child: tickets.isEmpty
              ? ListView(
                  children: [
                    const SizedBox(height: AppSpacing.xl),
                    AppStatusView(
                      title: l10n.noTicketsTitle,
                      message: l10n.noTicketsMessage,
                      icon: Icons.support_agent_rounded,
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    96, // Clear of the floating button.
                  ),
                  children: [
                    for (final t in tickets)
                      Card(
                        child: ListTile(
                          title: Text(t.subject),
                          subtitle: Text(
                            [
                              _status(l10n, t.status),
                              _categoryLabel(l10n, t.category),
                              if (t.lastMessageAt case final at?)
                                _date(context, at),
                            ].join(' · '),
                          ),
                          leading: Icon(
                            t.closed
                                ? Icons.check_circle_outline_rounded
                                : Icons.mark_chat_unread_outlined,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => onOpen(t.id),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class NewTicketScreen extends ConsumerStatefulWidget {
  const NewTicketScreen({super.key, required this.onCreated});
  final ValueChanged<String> onCreated;

  @override
  ConsumerState<NewTicketScreen> createState() => _NewTicketScreenState();
}

class _NewTicketScreenState extends ConsumerState<NewTicketScreen> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String _category = 'technical';
  bool _urgent = false;
  TicketImage? _image;
  bool _busy = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final ticket = await ref
          .read(supportRepositoryProvider)
          .create(
            subject: _subject.text,
            category: _category,
            urgent: _urgent,
            message: _message.text,
            image: _image,
          );
      ref.invalidate(ticketsProvider);
      widget.onCreated(ticket.id);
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
    String? minLength(String? v, int min) =>
        (v ?? '').trim().length < min ? l10n.minCharacters(min) : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.newTicket)),
      body: ResponsiveContent(
        maxWidth: AppDimensions.formMaxWidth,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _subject,
                maxLength: 160,
                decoration: InputDecoration(labelText: l10n.ticketSubject),
                validator: (v) => minLength(v, 5),
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _category,
                decoration: InputDecoration(labelText: l10n.ticketCategory),
                items: [
                  for (final c in ticketCategories)
                    DropdownMenuItem(
                      value: c,
                      child: Text(_categoryLabel(l10n, c)),
                    ),
                ],
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _message,
                minLines: 4,
                maxLines: 10,
                maxLength: 5000,
                decoration: InputDecoration(
                  labelText: l10n.ticketMessage,
                  alignLabelWithHint: true,
                ),
                validator: (v) => minLength(v, 10),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _urgent,
                onChanged: (v) => setState(() => _urgent = v),
                title: Text(l10n.ticketUrgent),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final image = await _pickImage(context);
                  if (image != null) setState(() => _image = image);
                },
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _image?.name ?? l10n.attachScreenshot,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _busy ? null : _send,
                child: Text(l10n.send),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TicketScreen extends ConsumerStatefulWidget {
  const TicketScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends ConsumerState<TicketScreen> {
  final _reply = TextEditingController();
  TicketImage? _image;
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    if (_reply.text.trim().length < 10) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.minCharacters(10))));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(supportRepositoryProvider)
          .reply(widget.ticketId, _reply.text, image: _image);
      _reply.clear();
      setState(() => _image = null);
      ref
        ..invalidate(ticketProvider(widget.ticketId))
        ..invalidate(ticketsProvider);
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
    final theme = Theme.of(context);
    final state = ref.watch(ticketProvider(widget.ticketId));
    final closed = state.value?.$1.closed ?? true;
    return Scaffold(
      appBar: AppBar(title: Text(state.value?.$1.subject ?? l10n.supportTitle)),
      body: AsyncBody(
        value: state,
        onRetry: () => ref.invalidate(ticketProvider(widget.ticketId)),
        data: (data) {
          final (ticket, messages) = data;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                '${_status(l10n, ticket.status)} · ${_categoryLabel(l10n, ticket.category)}',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final m in messages)
                Align(
                  alignment: m.fromStaff
                      ? AlignmentDirectional.centerStart
                      : AlignmentDirectional.centerEnd,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Card(
                      color: m.fromStaff
                          ? theme.colorScheme.surfaceContainerHighest
                          : theme.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.fromStaff ? m.author : l10n.you,
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            SelectableText(m.body),
                            if (m.attachmentName case final name?)
                              Text(
                                '📎 $name',
                                style: theme.textTheme.bodySmall,
                              ),
                            if (m.createdAt case final at?)
                              Text(
                                _date(context, at),
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (ticket.closed)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Text(
                    l10n.ticketClosedNote,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: closed
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  MediaQuery.viewInsetsOf(context).bottom + AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: _image?.name ?? l10n.attachScreenshot,
                      isSelected: _image != null,
                      onPressed: () async {
                        final image = await _pickImage(context);
                        if (image != null) setState(() => _image = image);
                      },
                      icon: const Icon(Icons.image_outlined),
                      selectedIcon: const Icon(Icons.image_rounded),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _reply,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 5000,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                        decoration: InputDecoration(hintText: l10n.writeReply),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: l10n.send,
                      onPressed: _busy ? null : _send,
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  NotificationSettings? _local;
  bool _saving = false;

  /// Saves every change immediately; rolls back on failure.
  Future<void> _update(NotificationSettings next) async {
    final l10n = AppLocalizations.of(context);
    final previous = _local;
    setState(() {
      _local = next;
      _saving = true;
    });
    try {
      final saved = await ref
          .read(notificationSettingsRepositoryProvider)
          .save(next);
      if (mounted) setState(() => _local = saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _local = previous);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(denialMessage(l10n, error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<String?> _pickTime(String current) async {
    final parts = current.split(':').map(int.parse).toList();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
    );
    if (picked == null) return null;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(picked.hour)}:${two(picked.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationSettings)),
      body: AsyncBody(
        value: ref.watch(notificationSettingsProvider),
        onRetry: () => ref.invalidate(notificationSettingsProvider),
        data: (loaded) {
          final s = _local ?? loaded;
          final busy = _saving;
          return ResponsiveContent(
            maxWidth: AppDimensions.formMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  value: s.courseUpdates,
                  onChanged: busy
                      ? null
                      : (v) => _update(s.copyWith(courseUpdates: v)),
                  title: Text(l10n.prefCourseUpdates),
                  subtitle: Text(l10n.prefCourseUpdatesHint),
                ),
                SwitchListTile(
                  value: s.learningReminders,
                  onChanged: busy
                      ? null
                      : (v) => _update(s.copyWith(learningReminders: v)),
                  title: Text(l10n.prefReminders),
                  subtitle: Text(l10n.prefRemindersHint),
                ),
                if (s.learningReminders)
                  ListTile(
                    title: Text(l10n.prefReminderTime),
                    trailing: Text(
                      s.reminderTime,
                      textDirection: TextDirection.ltr,
                    ),
                    onTap: busy
                        ? null
                        : () async {
                            final t = await _pickTime(s.reminderTime);
                            if (t != null) {
                              await _update(s.copyWith(reminderTime: t));
                            }
                          },
                  ),
                SwitchListTile(
                  value: s.paymentUpdates,
                  onChanged: busy
                      ? null
                      : (v) => _update(s.copyWith(paymentUpdates: v)),
                  title: Text(l10n.prefPayments),
                ),
                const Divider(),
                SwitchListTile(
                  value: s.quietHours,
                  onChanged: busy
                      ? null
                      : (v) => _update(s.copyWith(quietHours: v)),
                  title: Text(l10n.prefQuietHours),
                  subtitle: Text(l10n.prefQuietHoursHint),
                ),
                if (s.quietHours) ...[
                  ListTile(
                    title: Text(l10n.prefQuietFrom),
                    trailing: Text(
                      s.quietStart,
                      textDirection: TextDirection.ltr,
                    ),
                    onTap: busy
                        ? null
                        : () async {
                            final t = await _pickTime(s.quietStart);
                            if (t != null) {
                              await _update(s.copyWith(quietStart: t));
                            }
                          },
                  ),
                  ListTile(
                    title: Text(l10n.prefQuietTo),
                    trailing: Text(
                      s.quietEnd,
                      textDirection: TextDirection.ltr,
                    ),
                    onTap: busy
                        ? null
                        : () async {
                            final t = await _pickTime(s.quietEnd);
                            if (t != null) {
                              await _update(s.copyWith(quietEnd: t));
                            }
                          },
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    l10n.prefTimezoneNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
