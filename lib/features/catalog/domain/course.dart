/// Course as served by CourseResource. Arabic is primary; `…En` is optional.
final class Course {
  const Course({
    required this.id,
    required this.title,
    this.titleEn,
    this.summary,
    this.summaryEn,
    this.description,
    this.descriptionEn,
    this.imageUrl,
    this.category,
    this.grade,
    this.level,
    this.isFree = false,
    this.price = 0,
    this.rating = 0,
    this.enrolledCount = 0,
    this.instructor,
    this.instructorEn,
    this.lessons = const [],
  });
  final String id;
  final String title;
  final String? titleEn;
  final String? summary;
  final String? summaryEn;
  final String? description;
  final String? descriptionEn;
  final String? imageUrl;
  final String? category;
  final String? grade;
  final String? level;
  final bool isFree;
  final double price;
  final double rating;
  final int enrolledCount;
  final String? instructor;
  final String? instructorEn;
  final List<Lesson> lessons;

  int get durationMinutes =>
      lessons.fold(0, (total, lesson) => total + lesson.durationMinutes);

  Lesson? lesson(String id) =>
      lessons.where((lesson) => lesson.id == id).firstOrNull;

  /// Lessons grouped by unit, in server order.
  List<LessonUnit> get units {
    final units = <LessonUnit>[];
    for (final lesson in lessons) {
      if (units.isEmpty || units.last.title != lesson.unitTitle) {
        units.add(LessonUnit(lesson.unitTitle, lesson.unitTitleEn, []));
      }
      units.last.lessons.add(lesson);
    }
    return units;
  }
}

final class LessonUnit {
  LessonUnit(this.title, this.titleEn, this.lessons);
  final String? title;
  final String? titleEn;
  final List<Lesson> lessons;
}

final class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    this.titleEn,
    this.durationMinutes = 0,
    this.preview = false,
    this.locked = false,
    this.unitTitle,
    this.unitTitleEn,
    this.videoUrl,
    this.sections = const [],
    this.documents = const [],
    this.rules = const CompletionRules(),
    this.state = const LearningState(),
    this.practices = const [],
    this.assignments = const [],
    this.transcript = const [],
    this.transcriptEn = const [],
    this.captions = const [],
  });

  /// The lesson slug; the student API addresses lessons by slug.
  final String id;
  final String title;
  final String? titleEn;
  final int durationMinutes;
  final bool preview;
  final bool locked;
  final String? unitTitle;
  final String? unitTitleEn;

  /// Null when the student has no content access.
  final String? videoUrl;
  final List<LessonSection> sections;
  final List<LessonDocument> documents;
  final CompletionRules rules;
  final LearningState state;
  final List<LessonPractice> practices;
  final List<LessonAssignment> assignments;

  /// Paragraphs; empty without content access.
  final List<String> transcript;
  final List<String> transcriptEn;
  final List<CaptionCue> captions;

  bool get hasContent =>
      videoUrl != null || sections.isNotEmpty || documents.isNotEmpty;

  /// YouTube/Vimeo/Drive can't report playback time, so the server instead
  /// accepts an explicit "I watched it" confirmation for them.
  bool get isEmbeddedVideo {
    final host = Uri.tryParse(videoUrl ?? '')?.host.toLowerCase() ?? '';
    return RegExp(
      r'(^|\.)(youtube\.com|youtu\.be|vimeo\.com|drive\.google\.com)$',
    ).hasMatch(host);
  }
}

final class CompletionRules {
  const CompletionRules({
    this.requireContentOpened = false,
    this.requirePracticePassed = false,
    this.minimumVideoSeconds = 0,
  });
  final bool requireContentOpened;
  final bool requirePracticePassed;
  final int minimumVideoSeconds;
}

/// A practice quiz attached to a lesson.
final class LessonPractice {
  const LessonPractice({
    required this.id,
    required this.title,
    this.titleEn,
    this.questionCount = 0,
    this.passed = false,
    this.bestScore,
  });
  final int id;
  final String title;
  final String? titleEn;
  final int questionCount;
  final bool passed;
  final double? bestScore;
}

/// An assignment attached to a lesson (details load on its own screen).
final class LessonAssignment {
  const LessonAssignment({
    required this.id,
    required this.title,
    this.titleEn,
    this.status = 'ready',
  });
  final int id;
  final String title;
  final String? titleEn;
  final String status;
}

/// One timed video caption.
final class CaptionCue {
  const CaptionCue(this.start, this.end, this.text);
  final Duration start;
  final Duration end;
  final String text;
}

final class LearningState {
  const LearningState({
    this.contentOpened = false,
    this.videoConfirmed = false,
    this.practicePassed = false,
    this.playbackSeconds = 0,
  });
  final bool contentOpened;
  final bool videoConfirmed;
  final bool practicePassed;
  final int playbackSeconds;
}

/// A lesson PDF/resource. Opened through a short-lived signed URL.
final class LessonDocument {
  const LessonDocument({
    required this.mediaId,
    required this.name,
    this.size = 0,
  });
  final int mediaId;
  final String name;
  final int size;
}

/// One structured lesson block. Field use depends on [type]; see the web
/// CoursePlayer and backend LessonSection::TYPES.
final class LessonSection {
  const LessonSection({
    required this.type,
    this.title,
    this.text,
    this.items = const [],
    this.fields = const [],
    this.code,
    this.expectedOutput,
    this.formula,
    this.tableRows = const [],
    this.imageUrl,
    this.imageAlt,
    this.question,
  });
  final String type;
  final String? title;
  final String? text;
  final List<String> items;

  /// Labeled parts of worked examples, mistakes and code problems.
  final List<(SectionField, String)> fields;
  final String? code;
  final String? expectedOutput;
  final String? formula;
  final List<List<String>> tableRows;
  final String? imageUrl;
  final String? imageAlt;
  final SectionQuestion? question;
}

enum SectionField {
  problem,
  thinking,
  solution,
  explanation,
  keyLesson,
  logic,
  tryIt,
  mistake,
  correction,
}

final class SectionQuestion {
  const SectionQuestion({
    this.prompt,
    this.options = const [],
    this.answer,
    this.explanation,
  });
  final String? prompt;
  final List<String> options;
  final String? answer;
  final String? explanation;
}

/// A grade's ordered course sequence (`/learning-paths`).
final class LearningPath {
  const LearningPath({
    required this.id,
    required this.name,
    required this.courseIds,
    this.nameEn,
    this.description,
    this.descriptionEn,
    this.durationMinutes = 0,
  });

  /// The grade code.
  final String id;
  final String name;
  final String? nameEn;
  final String? description;
  final String? descriptionEn;
  final int durationMinutes;

  /// In study order; each step's prerequisite is the one before it.
  final List<String> courseIds;
}
