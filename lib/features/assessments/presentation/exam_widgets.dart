import 'package:flutter/material.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../learning/presentation/lesson_sections.dart';
import '../domain/assessment.dart';

/// Arabic options only when they line up one-to-one with the originals.
List<String> optionsFor(BuildContext context, Question q) =>
    context.isArabic && q.optionsAr.length == q.options.length
    ? q.optionsAr
    : q.options;

String blockedMessage(
  AppLocalizations l10n,
  ExamPolicy policy,
  String Function(DateTime) date,
) => switch (policy.blockedReason) {
  'attempt_limit' => l10n.blockedAttemptLimit,
  'already_passed' => l10n.blockedAlreadyPassed,
  'retry_delay' when policy.retryAvailableAt != null => l10n.blockedRetryAt(
    date(policy.retryAvailableAt!),
  ),
  'upcoming' => l10n.blockedUpcoming,
  'closed' => l10n.blockedClosed,
  _ => l10n.blockedGeneric,
};

/// One question with its answer control. [answer] follows [Answers] types.
class QuestionView extends StatefulWidget {
  const QuestionView({
    super.key,
    required this.question,
    required this.answer,
    required this.onChanged,
  });
  final Question question;
  final Object? answer;
  final ValueChanged<Object?> onChanged;

  @override
  State<QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<QuestionView> {
  late final _text = TextEditingController(
    text: widget.answer is String ? widget.answer! as String : '',
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final q = widget.question;
    final prompt = context.pick(q.promptAr, q.prompt);
    final options = optionsFor(context, q);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: ContentText(prompt, style: theme.textTheme.titleMedium),
        ),
        if (q.type == QuestionType.multiple) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.selectAllThatApply, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: AppSpacing.md),
        if (q.type == QuestionType.text)
          TextField(
            controller: _text,
            maxLength: 1000, // Mirrors server normalization.
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(labelText: l10n.yourAnswer),
            onChanged: (value) =>
                widget.onChanged(value.trim().isEmpty ? null : value),
          )
        else
          for (final (index, option) in options.indexed) ...[
            _OptionTile(
              label: option,
              multiple: q.type == QuestionType.multiple,
              selected: switch (widget.answer) {
                final int v => v == index,
                final List<int> v => v.contains(index),
                _ => false,
              },
              onTap: () {
                if (q.type == QuestionType.single) {
                  widget.onChanged(index);
                  return;
                }
                final current = {...?(widget.answer as List<int>?)};
                current.contains(index)
                    ? current.remove(index)
                    : current.add(index);
                widget.onChanged(
                  current.isEmpty ? null : (current.toList()..sort()),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.multiple,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool multiple;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      checked: multiple ? selected : null,
      selected: multiple ? null : selected,
      inMutuallyExclusiveGroup: !multiple,
      button: true,
      child: Material(
        color: selected
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radius),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      multiple
                          ? (selected
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded)
                          : (selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_unchecked_rounded),
                      color: selected ? scheme.primary : scheme.outline,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: ContentText(label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Post-submit review of one question; only shown when the teacher allows.
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.number,
    required this.question,
    required this.item,
  });
  final int number;
  final Question question;
  final ReviewItem item;

  String _describe(BuildContext context, Object? value) {
    final options = optionsFor(context, question);
    String at(int i) => i >= 0 && i < options.length ? options[i] : '—';
    return switch (value) {
      final int v => at(v),
      final List<Object?> v => v.whereType<int>().map(at).join('، '),
      final String v => v,
      _ => AppLocalizations.of(context).notAnswered,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final correctValue = switch (question.type) {
      QuestionType.multiple => item.correctOptions,
      QuestionType.text => item.correctAnswer,
      QuestionType.single => item.correctOption,
    };
    final explanation = context.pick(item.explanationAr, item.explanation);
    final color = item.correct ? palette.success : theme.colorScheme.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  item.correct
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: color,
                  semanticLabel: item.correct ? l10n.correct : l10n.incorrect,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l10n.questionNumber(number),
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ContentText(context.pick(question.promptAr, question.prompt)),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.yourAnswerIs(_describe(context, item.selected))),
            if (!item.correct && correctValue != null)
              Text(
                l10n.correctAnswerIs(_describe(context, correctValue)),
                style: TextStyle(
                  color: palette.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (explanation.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              ContentText(explanation, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
