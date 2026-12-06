import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../learning/presentation/learning_providers.dart';
import '../domain/course.dart';
import 'catalog_providers.dart';
import 'course_widgets.dart';
import 'learning_paths.dart';

enum _Filter { all, mine, free }

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({
    super.key,
    required this.onOpenCourse,
    required this.onOpenPath,
  });
  final ValueChanged<String> onOpenCourse;
  final ValueChanged<String> onOpenPath;

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Course course, Set<String> enrolled) {
    final filterOk = switch (_filter) {
      _Filter.all => true,
      _Filter.mine => enrolled.contains(course.id),
      _Filter.free => course.isFree,
    };
    if (!filterOk) return false;
    if (_query.isEmpty) return true;
    final haystack = [
      course.title,
      course.titleEn,
      course.summary,
      course.summaryEn,
      course.category,
      course.instructor,
      course.instructorEn,
    ].whereType<String>().join(' ').toLowerCase();
    return haystack.contains(_query);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(catalogProvider);
    final overview = ref.watch(learningOverviewProvider).value;
    final enrolled = overview?.enrolledIds ?? const <String>{};
    return Scaffold(
      appBar: AppBar(title: Text(l10n.coursesTab)),
      body: AsyncBody(
        value: catalog,
        onRetry: () => ref.invalidate(catalogProvider),
        loading: const SkeletonList(itemHeight: 260),
        data: (courses) {
          final visible = courses.where((c) => _matches(c, enrolled)).toList();
          return RefreshIndicator(
            onRefresh: () {
              ref
                ..invalidate(learningOverviewProvider)
                ..invalidate(learningPathsProvider);
              return ref.refresh(catalogProvider.future);
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                final gutter =
                    constraints.maxWidth >= AppDimensions.tabletBreakpoint
                    ? AppSpacing.xl
                    : AppSpacing.md;
                final columns = (constraints.maxWidth / 380).floor().clamp(
                  1,
                  3,
                );
                final rows = (visible.length / columns).ceil();
                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_query.isEmpty && _filter == _Filter.all)
                              LearningPathsStrip(onOpenPath: widget.onOpenPath),
                            TextField(
                              controller: _search,
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: l10n.searchCourses,
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: _query.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: l10n.clearSearch,
                                        icon: const Icon(Icons.close_rounded),
                                        onPressed: () {
                                          _search.clear();
                                          setState(() => _query = '');
                                        },
                                      ),
                              ),
                              onChanged: (value) => setState(
                                () => _query = value.trim().toLowerCase(),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final filter in _Filter.values)
                                  ChoiceChip(
                                    label: Text(switch (filter) {
                                      _Filter.all => l10n.filterAll,
                                      _Filter.mine => l10n.filterMine,
                                      _Filter.free => l10n.filterFree,
                                    }),
                                    selected: _filter == filter,
                                    onSelected: (_) =>
                                        setState(() => _filter = filter),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                l10n.courseResults(visible.length),
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ),
                      ),
                    ),
                    if (visible.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: AppStatusView(
                            title: l10n.noCoursesTitle,
                            message: l10n.noCoursesMessage,
                            icon: Icons.search_off_rounded,
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          0,
                          gutter,
                          AppSpacing.xl,
                        ),
                        sliver: SliverList.separated(
                          itemCount: rows,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (context, row) => Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var col = 0; col < columns; col++) ...[
                                if (col > 0)
                                  const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: row * columns + col < visible.length
                                      ? _card(
                                          context,
                                          visible[row * columns + col],
                                          overview?.completedIn(
                                            visible[row * columns + col].id,
                                          ),
                                          enrolled,
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _card(
    BuildContext context,
    Course course,
    Set<String>? completed,
    Set<String> enrolled,
  ) {
    final isEnrolled = enrolled.contains(course.id);
    return CourseCard(
      key: ValueKey(course.id),
      course: course,
      enrolled: isEnrolled,
      progress: isEnrolled && course.lessons.isNotEmpty
          ? (completed?.length ?? 0) / course.lessons.length
          : null,
      onTap: () => widget.onOpenCourse(course.id),
    );
  }
}
