import 'package:flutter/material.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../catalog/domain/course.dart';

class ContentText extends StatelessWidget {
  const ContentText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textDirection: contentDirection(text),
    style: style ?? Theme.of(context).textTheme.bodyLarge,
  );
}

class LessonSectionView extends StatelessWidget {
  const LessonSectionView({super.key, required this.section});
  final LessonSection section;

  static const _callouts = {
    'important_note': (Icons.priority_high_rounded, _Tone.warning),
    'common_mistake': (Icons.report_gmailerrorred_rounded, _Tone.danger),
    'definition': (Icons.bookmark_outline_rounded, _Tone.info),
    'key_terms': (Icons.translate_rounded, _Tone.info),
    'objectives': (Icons.flag_outlined, _Tone.info),
    'summary': (Icons.lightbulb_outline_rounded, _Tone.success),
    'activity': (Icons.edit_note_rounded, _Tone.success),
    'challenge': (Icons.emoji_events_outlined, _Tone.warning),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = section;
    if (s.type == 'heading') {
      final text = s.title ?? s.text ?? '';
      return Semantics(
        header: true,
        child: ContentText(text, style: theme.textTheme.titleLarge),
      );
    }
    final body = <Widget>[
      if (s.title case final title?)
        Semantics(
          header: true,
          child: ContentText(title, style: theme.textTheme.titleMedium),
        ),
      if (s.text case final text?) ContentText(text),
      if (s.items.isNotEmpty) _Bullets(items: s.items),
      for (final (field, value) in s.fields)
        _LabeledField(field: field, value: value),
      if (s.code case final code?)
        _CodeBlock(code: code, output: s.expectedOutput),
      if (s.formula case final formula?) _Formula(formula: formula),
      if (s.tableRows.isNotEmpty) _ContentTable(rows: s.tableRows),
      if (s.imageUrl case final url?) _ContentImage(url: url, alt: s.imageAlt),
      if (s.question case final question?) _Question(question: question),
    ];
    if (body.isEmpty) return const SizedBox.shrink();
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < body.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          body[i],
        ],
      ],
    );
    final callout = _callouts[s.type];
    if (callout == null) return content;
    final color = callout.$2.color(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDimensions.radius),
        border: BorderDirectional(start: BorderSide(color: color, width: 4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(callout.$1, color: color)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: content),
        ],
      ),
    );
  }
}

enum _Tone {
  info,
  success,
  warning,
  danger;

  Color color(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    return switch (this) {
      _Tone.info => scheme.primary,
      _Tone.success => palette.success,
      _Tone.warning => palette.streak,
      _Tone.danger => scheme.error,
    };
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets({required this.items});
  final List<String> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final item in items)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Directionality(
            textDirection: contentDirection(item),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: AppSpacing.sm,
                      top: 2,
                    ),
                    child: Text('•', style: TextStyle(fontSize: 18)),
                  ),
                ),
                Expanded(child: ContentText(item)),
              ],
            ),
          ),
        ),
    ],
  );
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.field, required this.value});
  final SectionField field;
  final String value;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = switch (field) {
      SectionField.problem => l10n.fieldProblem,
      SectionField.thinking => l10n.fieldThinking,
      SectionField.solution => l10n.fieldSolution,
      SectionField.explanation => l10n.fieldExplanation,
      SectionField.keyLesson => l10n.fieldKeyLesson,
      SectionField.logic => l10n.fieldLogic,
      SectionField.tryIt => l10n.fieldTryIt,
      SectionField.mistake => l10n.fieldMistake,
      SectionField.correction => l10n.fieldCorrection,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 2),
        ContentText(value),
      ],
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code, this.output});
  final String code;
  final String? output;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 14, height: 1.5);
    Widget block(String text, Color background, Color foreground) => Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SelectableText(text, style: mono.copyWith(color: foreground)),
      ),
    );
    // Code reads left-to-right in every UI language.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          block(code, const Color(0xFF0F172A), const Color(0xFFE2E8F0)),
          if (output != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Directionality(
              textDirection: Directionality.of(context),
              child: Text(
                l10n.expectedOutput,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            block(
              output!,
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
              Theme.of(context).colorScheme.onSurface,
            ),
          ],
        ],
      ),
    );
  }
}

class _Formula extends StatelessWidget {
  const _Formula({required this.formula});
  final String formula;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(12),
    ),
    child: SelectableText(
      formula,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
    ),
  );
}

class _ContentTable extends StatelessWidget {
  const _ContentTable({required this.rows});
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final columns = rows.fold<int>(
      0,
      (max, row) => row.length > max ? row.length : max,
    );
    final border = Theme.of(context).colorScheme.outlineVariant;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder.all(
          color: border,
          borderRadius: BorderRadius.circular(8),
        ),
        children: [
          for (var r = 0; r < rows.length; r++)
            TableRow(
              decoration: r == 0
                  ? BoxDecoration(color: border.withValues(alpha: 0.4))
                  : null,
              children: [
                for (var c = 0; c < columns; c++)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: ContentText(
                        c < rows[r].length ? rows[r][c] : '',
                        style: r == 0
                            ? Theme.of(context).textTheme.labelLarge
                            : Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ContentImage extends StatelessWidget {
  const _ContentImage({required this.url, this.alt});
  final String url;
  final String? alt;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: LayoutBuilder(
      builder: (context, constraints) => Image.network(
        url,
        semanticLabel: alt,
        excludeFromSemantics: alt == null,
        cacheWidth:
            (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                .round(),
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    ),
  );
}

class _Question extends StatelessWidget {
  const _Question({required this.question});
  final SectionQuestion question;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reveal = [question.answer, question.explanation].whereType<String>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (question.prompt case final prompt?)
          ContentText(prompt, style: Theme.of(context).textTheme.titleSmall),
        for (final (index, option) in question.options.indexed)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: ContentText('${String.fromCharCode(65 + index)}. $option'),
          ),
        if (reveal.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.showAnswer),
              childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final text in reveal) ContentText(text)],
            ),
          ),
      ],
    );
  }
}
