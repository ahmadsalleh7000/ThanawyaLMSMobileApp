/// A course exam or a lesson practice quiz. Laravel scores every answer;
/// questions never carry correct answers (only a submitted result does).
enum ExamKind { exam, quiz }

/// Addresses one exam or quiz on the API.
final class ExamRef {
  const ExamRef.exam(this.courseId)
    : kind = ExamKind.exam,
      lessonId = null,
      quizId = null;
  const ExamRef.quiz(this.courseId, String this.lessonId, int this.quizId)
    : kind = ExamKind.quiz;
  final ExamKind kind;
  final String courseId;
  final String? lessonId;
  final int? quizId;

  @override
  bool operator ==(Object other) =>
      other is ExamRef &&
      other.kind == kind &&
      other.courseId == courseId &&
      other.lessonId == lessonId &&
      other.quizId == quizId;

  @override
  int get hashCode => Object.hash(kind, courseId, lessonId, quizId);
}

enum QuestionType { single, multiple, text }

final class Question {
  const Question({
    required this.id,
    required this.type,
    required this.prompt,
    this.promptAr,
    this.options = const [],
    this.optionsAr = const [],
  });
  final int id;
  final QuestionType type;
  final String prompt;
  final String? promptAr;
  final List<String> options;
  final List<String> optionsAr;
}

/// Server attempt rules for this student.
final class ExamPolicy {
  const ExamPolicy({
    this.canAttempt = true,
    this.blockedReason,
    this.attemptsRemaining,
    this.retryAvailableAt,
  });
  final bool canAttempt;

  /// attempt_limit, already_passed, retry_delay, upcoming, closed…
  final String? blockedReason;
  final int? attemptsRemaining;
  final DateTime? retryAvailableAt;
}

/// Answer values: `int` (single), sorted `List<int>` (multiple), `String`.
typedef Answers = Map<int, Object>;

final class ExamDraft {
  const ExamDraft({
    required this.id,
    required this.answers,
    required this.currentIndex,
    this.secondsLeft,
  });
  final int id;
  final Answers answers;
  final int currentIndex;

  /// Null when untimed. Seconds, so the phone's clock never matters.
  final int? secondsLeft;
}

final class AttemptSummary {
  const AttemptSummary({
    required this.id,
    required this.score,
    required this.passed,
    this.submittedAt,
  });
  final int id;
  final double score;
  final bool passed;
  final DateTime? submittedAt;
}

final class ExamSession {
  const ExamSession({
    required this.ref,
    required this.id,
    required this.questions,
    required this.passingScore,
    this.title,
    this.titleEn,
    this.instructions,
    this.instructionsEn,
    this.durationMinutes,
    this.allowNavigation = true,
    this.requireAllAnswers = false,
    this.policy = const ExamPolicy(),
    this.draft,
    this.attempts = const [],
  });
  final ExamRef ref;
  final int id;
  final String? title;
  final String? titleEn;
  final String? instructions;
  final String? instructionsEn;
  final List<Question> questions;
  final int passingScore;
  final int? durationMinutes;
  final bool allowNavigation;
  final bool requireAllAnswers;
  final ExamPolicy policy;
  final ExamDraft? draft;
  final List<AttemptSummary> attempts;
}

final class ReviewItem {
  const ReviewItem({
    required this.questionId,
    required this.correct,
    this.selected,
    this.correctOption,
    this.correctOptions = const [],
    this.correctAnswer,
    this.explanation,
    this.explanationAr,
  });
  final int questionId;
  final bool correct;
  final Object? selected;
  final int? correctOption;
  final List<int> correctOptions;
  final String? correctAnswer;
  final String? explanation;
  final String? explanationAr;
}

final class ExamResult {
  const ExamResult({
    required this.attemptId,
    required this.score,
    required this.correct,
    required this.total,
    required this.passed,
    this.certificateId,
    this.policy = const ExamPolicy(),
    this.review = const [],
  });
  final int attemptId;
  final double score;
  final int correct;
  final int total;
  final bool passed;
  final String? certificateId;
  final ExamPolicy policy;

  /// Empty when the teacher hides correct answers.
  final List<ReviewItem> review;
}

/// One row of the student's assessment hub.
final class HubItem {
  const HubItem({
    required this.ref,
    required this.id,
    required this.title,
    required this.courseTitle,
    this.titleEn,
    this.courseTitleEn,
    this.lessonTitle,
    this.lessonTitleEn,
    this.questionCount = 0,
    this.durationMinutes,
    this.passingScore = 70,
    this.bestScore,
    this.attemptsCount = 0,
    this.result = 'not_started',
    this.dueAt,
    this.canStart = true,
    this.blockedReason,
    this.hasDraft = false,
  });
  final ExamRef ref;
  final int id;
  final String title;
  final String? titleEn;
  final String courseTitle;
  final String? courseTitleEn;
  final String? lessonTitle;
  final String? lessonTitleEn;
  final int questionCount;
  final int? durationMinutes;
  final int passingScore;
  final double? bestScore;
  final int attemptsCount;

  /// not_started, in_progress, passed, needs_review.
  final String result;
  final DateTime? dueAt;
  final bool canStart;
  final String? blockedReason;
  final bool hasDraft;
}

abstract interface class AssessmentRepository {
  Future<List<HubItem>> hub();
  Future<ExamSession> load(ExamRef ref);
  Future<ExamDraft> start(ExamRef ref);
  Future<ExamDraft> saveDraft(
    ExamRef ref, {
    required int draftId,
    required Answers answers,
    required int currentIndex,
  });

  /// Idempotent per draft: a retried submit returns the same attempt.
  Future<ExamResult> submit(
    ExamRef ref, {
    required int draftId,
    required Answers answers,
  });
}
