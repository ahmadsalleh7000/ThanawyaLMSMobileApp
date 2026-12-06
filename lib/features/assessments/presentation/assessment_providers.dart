import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/assessment.dart';

final assessmentRepositoryProvider = Provider<AssessmentRepository>(
  (ref) =>
      throw StateError('AssessmentRepository must be supplied by bootstrap.'),
);

final assessmentHubProvider = FutureProvider<List<HubItem>>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(assessmentRepositoryProvider).hub();
});

final examSessionProvider = FutureProvider.autoDispose
    .family<ExamSession, ExamRef>((ref, exam) {
      ref.watch(sessionUserIdProvider);
      return ref.watch(assessmentRepositoryProvider).load(exam);
    });

/// The course's final exam from the hub, if it has one.
final courseExamProvider = Provider.family<HubItem?, String>((ref, courseId) {
  final items = ref.watch(assessmentHubProvider).value ?? const [];
  return items
      .where((i) => i.ref.kind == ExamKind.exam && i.ref.courseId == courseId)
      .firstOrNull;
});
