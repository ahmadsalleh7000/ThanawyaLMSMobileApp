import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../learning/presentation/lesson_sections.dart';
import '../domain/community.dart';
import 'community_providers.dart';

/// Read-only star row; one label for screen readers.
class Stars extends StatelessWidget {
  const Stars({super.key, required this.rating, this.size = 18});
  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).ratingLabel(rating.toStringAsFixed(1)),
    child: ExcludeSemantics(
      // Scales down instead of overflowing on narrow screens with large text.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                rating >= i
                    ? Icons.star_rounded
                    : rating >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
                size: size,
                color: AppPalette.of(context).streak,
              ),
          ],
        ),
      ),
    ),
  );
}

/// Summary line for the course page: average, count, and an entry point.
class ReviewsTile extends ConsumerWidget {
  const ReviewsTile({super.key, required this.courseId, required this.onOpen});
  final String courseId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(reviewsProvider(courseId)).value;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.reviews_outlined),
        title: Text(l10n.reviewsTitle),
        subtitle: page == null || page.count == 0
            ? Text(l10n.noReviewsYet)
            : Row(
                children: [
                  Stars(rating: page.average, size: 16),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      '${page.average.toStringAsFixed(1)} · ${l10n.reviewCount(page.count)}',
                    ),
                  ),
                ],
              ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onOpen,
      ),
    );
  }
}

class ReviewsScreen extends ConsumerStatefulWidget {
  const ReviewsScreen({super.key, required this.courseId});
  final String courseId;

  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  // Pages after the first; the provider holds page one and the summary.
  final _more = <Review>[];
  int _page = 1;
  bool _loadingMore = false;

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final next = await ref
          .read(communityRepositoryProvider)
          .reviews(widget.courseId, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _page++;
        _more.addAll(next.reviews);
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(denialMessage(AppLocalizations.of(context), error)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _reload() {
    setState(() {
      _more.clear();
      _page = 1;
    });
    ref.invalidate(reviewsProvider(widget.courseId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewsTitle)),
      body: AsyncBody(
        value: ref.watch(reviewsProvider(widget.courseId)),
        onRetry: _reload,
        data: (page) {
          final reviews = [...page.reviews, ..._more];
          return ResponsiveContent(
            maxWidth: AppDimensions.readingMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (page.count > 0)
                  Row(
                    children: [
                      Text(
                        page.average.toStringAsFixed(1),
                        style: theme.textTheme.displaySmall,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stars(rating: page.average, size: 22),
                            Text(l10n.reviewCount(page.count)),
                          ],
                        ),
                      ),
                    ],
                  ),
                if (page.canReview) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ReviewForm(
                    key: ObjectKey(page.own),
                    courseId: widget.courseId,
                    own: page.own,
                    onSaved: _reload,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (reviews.isEmpty)
                  Text(l10n.noReviewsYet, textAlign: TextAlign.center)
                else
                  for (final review in reviews) _ReviewCard(review: review),
                if (_page < page.lastPage)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: OutlinedButton(
                      onPressed: _loadingMore ? null : _loadMore,
                      child: Text(l10n.loadMore),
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

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(review.name, style: theme.textTheme.labelLarge),
                Stars(rating: review.rating.toDouble(), size: 16),
                if (review.date case final date?)
                  Text(
                    DateFormat.yMMMd(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).format(date),
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            ContentText(review.comment),
          ],
        ),
      ),
    );
  }
}

class _ReviewForm extends ConsumerStatefulWidget {
  const _ReviewForm({
    super.key,
    required this.courseId,
    required this.own,
    required this.onSaved,
  });
  final String courseId;
  final OwnReview? own;
  final VoidCallback onSaved;

  @override
  ConsumerState<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<_ReviewForm> {
  late int _rating = widget.own?.rating ?? 0;
  late final _comment = TextEditingController(text: widget.own?.comment ?? '');
  late bool _editing = widget.own == null;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
      widget.onSaved();
    } catch (error) {
      if (mounted) setState(() => _error = denialMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    if (_rating == 0 || _comment.text.trim().length < 10) {
      setState(() => _error = l10n.reviewInvalid);
      return;
    }
    _run(
      () => ref
          .read(communityRepositoryProvider)
          .saveReview(widget.courseId, rating: _rating, comment: _comment.text),
      l10n.reviewSent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final own = widget.own;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                own == null ? l10n.writeReview : l10n.yourReview,
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (own != null)
              Text(
                switch (own.status) {
                  'approved' => l10n.reviewApproved,
                  'rejected' => l10n.reviewRejected,
                  _ => l10n.reviewPending,
                },
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (own?.moderationNote case final note? when note.isNotEmpty)
              Text(note, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.sm),
            if (!_editing && own != null) ...[
              Stars(rating: own.rating.toDouble()),
              ContentText(own.comment),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  OutlinedButton(
                    onPressed: () => setState(() => _editing = true),
                    child: Text(l10n.editReview),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(communityRepositoryProvider)
                                .deleteReview(widget.courseId),
                            l10n.reviewDeleted,
                          ),
                    child: Text(l10n.delete),
                  ),
                ],
              ),
            ] else ...[
              Wrap(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: l10n.rateStars(i),
                      isSelected: _rating >= i,
                      onPressed: () => setState(() => _rating = i),
                      icon: const Icon(Icons.star_outline_rounded),
                      selectedIcon: Icon(
                        Icons.star_rounded,
                        color: AppPalette.of(context).streak,
                      ),
                    ),
                ],
              ),
              TextField(
                controller: _comment,
                minLines: 2,
                maxLines: 6,
                maxLength: 2000,
                decoration: InputDecoration(labelText: l10n.reviewComment),
              ),
              Text(l10n.reviewModerationNote, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(l10n.submitReview),
              ),
            ],
            if (_error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
