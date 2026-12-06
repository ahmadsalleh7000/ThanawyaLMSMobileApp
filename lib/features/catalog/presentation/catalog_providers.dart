import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/catalog_repository.dart';
import '../domain/course.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => throw StateError('CatalogRepository must be supplied by bootstrap.'),
);

/// Kept for the session: the catalog is small and every tab uses it.
final catalogProvider = FutureProvider<List<Course>>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(catalogRepositoryProvider).courses();
});

/// Full course with lesson bodies; released when no screen shows it.
final courseProvider = FutureProvider.autoDispose.family<Course, String>((
  ref,
  id,
) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(catalogRepositoryProvider).course(id);
});

/// Public and rarely changing; kept for the session.
final learningPathsProvider = FutureProvider<List<LearningPath>>(
  (ref) => ref.watch(catalogRepositoryProvider).learningPaths(),
);
