# Tebyan LMS API endpoint inventory

Analysis date: 29 November 2026. The 180 route entries below were obtained with `php artisan route:list --path=api --json` against the current backend working tree. GET entries also support HEAD as Laravel reports. Paths include the `/api` prefix. This inventory confirms route registration, not live endpoint behavior.

## Middleware interpretation

- `auth` means Sanctum bearer/session authentication plus `active` and `password.changed`; account eligibility and forced-password allowlists still apply.
- `student`, `parent`, and `teacher` add role middleware to the shared authenticated gates.
- `admin.api` or `content.manage` is the administrative permission required in addition to the shared gates. API login rejects admin accounts; those routes do not establish a mobile admin login.
- `signed` requires the original valid URL signature; it is not a normal unsigned public download.
- `throttle:n,m` represents the route-declared maximum attempts over m minutes. Network/proxy/global limits may add constraints. “No route throttle” means no additional route throttle is listed, not unlimited production access.
- Public routes can still enforce publication, preview, webhook signature, ownership via optional authentication, or other controller rules. Stripe webhooks are server-to-server and must not be called by the mobile app.

The application also appends locale, security-header, and metrics middleware globally. Controller policies and service eligibility checks are not exhaustively represented by this routing table.

## Group totals

| Group                                  | Route entries |
| -------------------------------------- | ------------- |
| Public and optional authentication API | 21            |
| Signed public links and streams        | 2             |
| Shared authenticated API               | 70            |
| Student API                            | 16            |
| Parent API                             | 9             |
| Teacher API                            | 21            |
| Administrative API                     | 41            |

## Public and optional authentication API

| Method | Registered path                                 | Handler source                                                                                                   | Access and route limits   |
| ------ | ----------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- | ------------------------- |
| POST   | `/api/auth/forgot-password`                     | [AccountRecoveryController.forgotPassword](../../backend/app/Http/Controllers/Api/AccountRecoveryController.php) | throttle:5,1              |
| GET    | `/api/auth/guardian-invitations/{token}`        | [GuardianInvitationController.show](../../backend/app/Http/Controllers/Api/GuardianInvitationController.php)     | throttle:20,1             |
| POST   | `/api/auth/guardian-invitations/{token}/accept` | [GuardianInvitationController.accept](../../backend/app/Http/Controllers/Api/GuardianInvitationController.php)   | throttle:5,10             |
| POST   | `/api/auth/login`                               | [AuthController.login](../../backend/app/Http/Controllers/Api/AuthController.php)                                | throttle:10,1             |
| POST   | `/api/auth/register`                            | [AuthController.register](../../backend/app/Http/Controllers/Api/AuthController.php)                             | throttle:10,1             |
| POST   | `/api/auth/register/promo-code`                 | [AuthController.quoteRegistrationPromo](../../backend/app/Http/Controllers/Api/AuthController.php)               | throttle:20,1             |
| POST   | `/api/auth/register/validate-field`             | [AuthController.validateRegistrationField](../../backend/app/Http/Controllers/Api/AuthController.php)            | throttle:30,1             |
| GET    | `/api/auth/registration-options`                | [RegistrationOptionsController](../../backend/app/Http/Controllers/Api/RegistrationOptionsController.php)        | throttle:30,1             |
| POST   | `/api/auth/reset-password`                      | [AccountRecoveryController.resetPassword](../../backend/app/Http/Controllers/Api/AccountRecoveryController.php)  | throttle:5,1              |
| GET    | `/api/bundles`                                  | [CommerceController.bundles](../../backend/app/Http/Controllers/Api/CommerceController.php)                      | public; no route throttle |
| GET    | `/api/bundles/{bundle}`                         | [CommerceController.bundle](../../backend/app/Http/Controllers/Api/CommerceController.php)                       | public; no route throttle |
| GET    | `/api/certificates/verify/{publicId}`           | [CertificateController.verify](../../backend/app/Http/Controllers/Api/CertificateController.php)                 | public; no route throttle |
| POST   | `/api/contact-messages`                         | [ContactMessageController.store](../../backend/app/Http/Controllers/Api/ContactMessageController.php)            | throttle:5,10             |
| GET    | `/api/courses`                                  | [CourseController.index](../../backend/app/Http/Controllers/Api/CourseController.php)                            | public; no route throttle |
| GET    | `/api/courses/{course}`                         | [CourseController.show](../../backend/app/Http/Controllers/Api/CourseController.php)                             | public; no route throttle |
| GET    | `/api/courses/{course}/reviews`                 | [CourseReviewController.index](../../backend/app/Http/Controllers/Api/CourseReviewController.php)                | public; no route throttle |
| GET    | `/api/learning-paths`                           | [CommerceController.learningPaths](../../backend/app/Http/Controllers/Api/CommerceController.php)                | public; no route throttle |
| GET    | `/api/learning-paths/{path}`                    | [CommerceController.learningPath](../../backend/app/Http/Controllers/Api/CommerceController.php)                 | public; no route throttle |
| GET    | `/api/media/{media}/offline`                    | [MediaController.offline](../../backend/app/Http/Controllers/Api/MediaController.php)                            | throttle:60,1             |
| GET    | `/api/media/{media}/preview`                    | [MediaController.preview](../../backend/app/Http/Controllers/Api/MediaController.php)                            | throttle:60,1             |
| POST   | `/api/payments/webhooks/stripe`                 | [StripeWebhookController](../../backend/app/Http/Controllers/Api/StripeWebhookController.php)                    | throttle:120,1            |

## Signed public links and streams

| Method | Registered path                      | Handler source                                                                                                | Access and route limits   |
| ------ | ------------------------------------ | ------------------------------------------------------------------------------------------------------------- | ------------------------- |
| GET    | `/api/auth/email/verify/{id}/{hash}` | [AccountRecoveryController.verifyEmail](../../backend/app/Http/Controllers/Api/AccountRecoveryController.php) | signed; throttle:10,1     |
| GET    | `/api/media/{media}/stream`          | [MediaController.stream](../../backend/app/Http/Controllers/Api/MediaController.php)                          | signed; no route throttle |

## Shared authenticated API

| Method | Registered path                                                               | Handler source                                                                                                         | Access and route limits |
| ------ | ----------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- | ----------------------- |
| POST   | `/api/auth/email/verification-notification`                                   | [AccountRecoveryController.resendVerification](../../backend/app/Http/Controllers/Api/AccountRecoveryController.php)   | auth; throttle:3,1      |
| PUT    | `/api/auth/forced-password`                                                   | [AuthController.setForcedPassword](../../backend/app/Http/Controllers/Api/AuthController.php)                          | auth; throttle:5,10     |
| POST   | `/api/auth/logout`                                                            | [AuthController.logout](../../backend/app/Http/Controllers/Api/AuthController.php)                                     | auth; no route throttle |
| GET    | `/api/auth/me`                                                                | [AuthController.me](../../backend/app/Http/Controllers/Api/AuthController.php)                                         | auth; no route throttle |
| PUT    | `/api/auth/password`                                                          | [AuthController.changePassword](../../backend/app/Http/Controllers/Api/AuthController.php)                             | auth; throttle:10,1     |
| GET    | `/api/auth/privacy/deletion`                                                  | [AccountPrivacyController.deletionStatus](../../backend/app/Http/Controllers/Api/AccountPrivacyController.php)         | auth; no route throttle |
| POST   | `/api/auth/privacy/deletion`                                                  | [AccountPrivacyController.requestDeletion](../../backend/app/Http/Controllers/Api/AccountPrivacyController.php)        | auth; throttle:3,60     |
| DELETE | `/api/auth/privacy/deletion`                                                  | [AccountPrivacyController.cancelDeletion](../../backend/app/Http/Controllers/Api/AccountPrivacyController.php)         | auth; throttle:3,60     |
| GET    | `/api/auth/privacy/export`                                                    | [AccountPrivacyController.export](../../backend/app/Http/Controllers/Api/AccountPrivacyController.php)                 | auth; throttle:2,60     |
| PATCH  | `/api/auth/profile`                                                           | [AuthController.updateProfile](../../backend/app/Http/Controllers/Api/AuthController.php)                              | auth; throttle:20,1     |
| GET    | `/api/courses/{course}/assessment`                                            | [AssessmentController.show](../../backend/app/Http/Controllers/Api/AssessmentController.php)                           | auth; no route throttle |
| PUT    | `/api/courses/{course}/assessment/draft`                                      | [AssessmentController.saveDraft](../../backend/app/Http/Controllers/Api/AssessmentController.php)                      | auth; throttle:120,1    |
| POST   | `/api/courses/{course}/assessment/start`                                      | [AssessmentController.start](../../backend/app/Http/Controllers/Api/AssessmentController.php)                          | auth; throttle:20,1     |
| POST   | `/api/courses/{course}/assessment/submit`                                     | [AssessmentController.submit](../../backend/app/Http/Controllers/Api/AssessmentController.php)                         | auth; throttle:10,1     |
| GET    | `/api/courses/{course}/certificate`                                           | [CertificateController.show](../../backend/app/Http/Controllers/Api/CertificateController.php)                         | auth; no route throttle |
| GET    | `/api/courses/{course}/certificate-status`                                    | [CertificateController.status](../../backend/app/Http/Controllers/Api/CertificateController.php)                       | auth; no route throttle |
| GET    | `/api/courses/{course}/discussion`                                            | [CourseDiscussionController.index](../../backend/app/Http/Controllers/Api/CourseDiscussionController.php)              | auth; throttle:300,1    |
| POST   | `/api/courses/{course}/discussion`                                            | [CourseDiscussionController.store](../../backend/app/Http/Controllers/Api/CourseDiscussionController.php)              | auth; throttle:120,1    |
| POST   | `/api/courses/{course}/discussion/{comment}/replies`                          | [CourseDiscussionController.reply](../../backend/app/Http/Controllers/Api/CourseDiscussionController.php)              | auth; throttle:120,1    |
| POST   | `/api/courses/{course}/enroll`                                                | [EnrollmentController.store](../../backend/app/Http/Controllers/Api/EnrollmentController.php)                          | auth; no route throttle |
| GET    | `/api/courses/{course}/lessons/{lesson}/assignments/{assignment}`             | [AssignmentController.show](../../backend/app/Http/Controllers/Api/AssignmentController.php)                           | auth; throttle:120,1    |
| GET    | `/api/courses/{course}/lessons/{lesson}/assignments/{assignment}/file`        | [AssignmentController.file](../../backend/app/Http/Controllers/Api/AssignmentController.php)                           | auth; throttle:60,1     |
| POST   | `/api/courses/{course}/lessons/{lesson}/assignments/{assignment}/submissions` | [AssignmentController.submit](../../backend/app/Http/Controllers/Api/AssignmentController.php)                         | auth; throttle:20,1     |
| GET    | `/api/courses/{course}/lessons/{lesson}/comments`                             | [LessonCommentController.index](../../backend/app/Http/Controllers/Api/LessonCommentController.php)                    | auth; throttle:300,1    |
| POST   | `/api/courses/{course}/lessons/{lesson}/comments`                             | [LessonCommentController.store](../../backend/app/Http/Controllers/Api/LessonCommentController.php)                    | auth; throttle:120,1    |
| PATCH  | `/api/courses/{course}/lessons/{lesson}/comments/{comment}`                   | [LessonCommentController.update](../../backend/app/Http/Controllers/Api/LessonCommentController.php)                   | auth; throttle:120,1    |
| DELETE | `/api/courses/{course}/lessons/{lesson}/comments/{comment}`                   | [LessonCommentController.destroy](../../backend/app/Http/Controllers/Api/LessonCommentController.php)                  | auth; throttle:120,1    |
| POST   | `/api/courses/{course}/lessons/{lesson}/comments/{comment}/replies`           | [LessonCommentController.reply](../../backend/app/Http/Controllers/Api/LessonCommentController.php)                    | auth; throttle:120,1    |
| POST   | `/api/courses/{course}/lessons/{lesson}/comments/{comment}/reports`           | [LessonCommentReportController.store](../../backend/app/Http/Controllers/Api/LessonCommentReportController.php)        | auth; throttle:10,10    |
| POST   | `/api/courses/{course}/lessons/{lesson}/complete`                             | [LearningController.complete](../../backend/app/Http/Controllers/Api/LearningController.php)                           | auth; no route throttle |
| GET    | `/api/courses/{course}/lessons/{lesson}/feedback`                             | [LessonFeedbackController.show](../../backend/app/Http/Controllers/Api/LessonFeedbackController.php)                   | auth; no route throttle |
| PUT    | `/api/courses/{course}/lessons/{lesson}/feedback`                             | [LessonFeedbackController.store](../../backend/app/Http/Controllers/Api/LessonFeedbackController.php)                  | auth; throttle:20,1     |
| GET    | `/api/courses/{course}/lessons/{lesson}/practice/{training}`                  | [LessonPracticeController.show](../../backend/app/Http/Controllers/Api/LessonPracticeController.php)                   | auth; no route throttle |
| POST   | `/api/courses/{course}/lessons/{lesson}/practice/{training}`                  | [LessonPracticeController.submit](../../backend/app/Http/Controllers/Api/LessonPracticeController.php)                 | auth; throttle:60,1     |
| PUT    | `/api/courses/{course}/lessons/{lesson}/practice/{training}/draft`            | [LessonPracticeController.saveDraft](../../backend/app/Http/Controllers/Api/LessonPracticeController.php)              | auth; throttle:120,1    |
| POST   | `/api/courses/{course}/lessons/{lesson}/practice/{training}/start`            | [LessonPracticeController.start](../../backend/app/Http/Controllers/Api/LessonPracticeController.php)                  | auth; throttle:20,1     |
| PATCH  | `/api/courses/{course}/lessons/{lesson}/workspace`                            | [LearningController.updateWorkspace](../../backend/app/Http/Controllers/Api/LearningController.php)                    | auth; throttle:120,1    |
| POST   | `/api/courses/{course}/reviews`                                               | [CourseReviewController.store](../../backend/app/Http/Controllers/Api/CourseReviewController.php)                      | auth; throttle:5,1      |
| DELETE | `/api/courses/{course}/reviews`                                               | [CourseReviewController.destroy](../../backend/app/Http/Controllers/Api/CourseReviewController.php)                    | auth; throttle:5,1      |
| GET    | `/api/me/announcements`                                                       | [NotificationController.announcements](../../backend/app/Http/Controllers/Api/NotificationController.php)              | auth; throttle:60,1     |
| GET    | `/api/me/assessment-attempts`                                                 | [AssessmentHistoryController.index](../../backend/app/Http/Controllers/Api/AssessmentHistoryController.php)            | auth; throttle:60,1     |
| GET    | `/api/me/assessment-review/{type}/{id}/{attempt}`                             | [StudentAssessmentHubController.review](../../backend/app/Http/Controllers/Api/StudentAssessmentHubController.php)     | auth; throttle:60,1     |
| GET    | `/api/me/assessments`                                                         | [StudentAssessmentHubController.index](../../backend/app/Http/Controllers/Api/StudentAssessmentHubController.php)      | auth; throttle:60,1     |
| GET    | `/api/me/assessments/{type}/{id}/attempts`                                    | [StudentAssessmentHubController.attempts](../../backend/app/Http/Controllers/Api/StudentAssessmentHubController.php)   | auth; throttle:60,1     |
| GET    | `/api/me/assignments`                                                         | [StudentAssignmentHubController.index](../../backend/app/Http/Controllers/Api/StudentAssignmentHubController.php)      | auth; throttle:60,1     |
| GET    | `/api/me/certificates`                                                        | [CertificateController.index](../../backend/app/Http/Controllers/Api/CertificateController.php)                        | auth; no route throttle |
| GET    | `/api/me/learning`                                                            | [LearningController.index](../../backend/app/Http/Controllers/Api/LearningController.php)                              | auth; no route throttle |
| GET    | `/api/me/learning-results`                                                    | [StudentLearningResultsController.index](../../backend/app/Http/Controllers/Api/StudentLearningResultsController.php)  | auth; throttle:60,1     |
| GET    | `/api/me/learning-summary`                                                    | [LearningController.summary](../../backend/app/Http/Controllers/Api/LearningController.php)                            | auth; no route throttle |
| GET    | `/api/me/notification-preferences`                                            | [NotificationPreferenceController.show](../../backend/app/Http/Controllers/Api/NotificationPreferenceController.php)   | auth; no route throttle |
| PUT    | `/api/me/notification-preferences`                                            | [NotificationPreferenceController.update](../../backend/app/Http/Controllers/Api/NotificationPreferenceController.php) | auth; throttle:10,1     |
| GET    | `/api/me/notifications`                                                       | [NotificationController.index](../../backend/app/Http/Controllers/Api/NotificationController.php)                      | auth; no route throttle |
| POST   | `/api/me/notifications/read-all`                                              | [NotificationController.markAllRead](../../backend/app/Http/Controllers/Api/NotificationController.php)                | auth; no route throttle |
| PATCH  | `/api/me/notifications/{notification}/read`                                   | [NotificationController.markRead](../../backend/app/Http/Controllers/Api/NotificationController.php)                   | auth; no route throttle |
| GET    | `/api/me/orders`                                                              | [PaymentController.orders](../../backend/app/Http/Controllers/Api/PaymentController.php)                               | auth; no route throttle |
| GET    | `/api/me/orders/{publicId}/invoice`                                           | [InvoiceController.download](../../backend/app/Http/Controllers/Api/InvoiceController.php)                             | auth; no route throttle |
| GET    | `/api/me/recommendations/weak-topics`                                         | [StudentRecommendationController.index](../../backend/app/Http/Controllers/Api/StudentRecommendationController.php)    | auth; throttle:30,1     |
| GET    | `/api/me/subscription`                                                        | [StudentSubscriptionController.show](../../backend/app/Http/Controllers/Api/StudentSubscriptionController.php)         | auth; throttle:60,1     |
| POST   | `/api/me/subscription/checkout`                                               | [StudentSubscriptionController.checkout](../../backend/app/Http/Controllers/Api/StudentSubscriptionController.php)     | auth; throttle:10,1     |
| GET    | `/api/me/wishlist`                                                            | [WishlistController.index](../../backend/app/Http/Controllers/Api/WishlistController.php)                              | auth; no route throttle |
| POST   | `/api/me/wishlist/{course}`                                                   | [WishlistController.toggle](../../backend/app/Http/Controllers/Api/WishlistController.php)                             | auth; no route throttle |
| GET    | `/api/media/{media}/access`                                                   | [MediaController.access](../../backend/app/Http/Controllers/Api/MediaController.php)                                   | auth; throttle:60,1     |
| POST   | `/api/payments/checkout`                                                      | [PaymentController.checkout](../../backend/app/Http/Controllers/Api/PaymentController.php)                             | auth; throttle:10,1     |
| POST   | `/api/payments/confirm`                                                       | [PaymentController.confirm](../../backend/app/Http/Controllers/Api/PaymentController.php)                              | auth; throttle:20,1     |
| POST   | `/api/payments/manual/submit`                                                 | [ManualPaymentController.submit](../../backend/app/Http/Controllers/Api/ManualPaymentController.php)                   | auth; throttle:5,1      |
| GET    | `/api/support/messages/{message}/attachment`                                  | [SupportTicketController.attachment](../../backend/app/Http/Controllers/Api/SupportTicketController.php)               | auth; no route throttle |
| GET    | `/api/support/tickets`                                                        | [SupportTicketController.index](../../backend/app/Http/Controllers/Api/SupportTicketController.php)                    | auth; no route throttle |
| POST   | `/api/support/tickets`                                                        | [SupportTicketController.store](../../backend/app/Http/Controllers/Api/SupportTicketController.php)                    | auth; throttle:8,10     |
| GET    | `/api/support/tickets/{publicId}`                                             | [SupportTicketController.show](../../backend/app/Http/Controllers/Api/SupportTicketController.php)                     | auth; no route throttle |
| POST   | `/api/support/tickets/{publicId}/messages`                                    | [SupportTicketController.reply](../../backend/app/Http/Controllers/Api/SupportTicketController.php)                    | auth; throttle:20,10    |

## Student API

| Method | Registered path                                         | Handler source                                                                                                        | Access and route limits          |
| ------ | ------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- | -------------------------------- |
| GET    | `/api/student/calendar`                                 | [StudentCalendarController](../../backend/app/Http/Controllers/Api/StudentCalendarController.php)                     | auth; student; no route throttle |
| PUT    | `/api/student/goals`                                    | [LearningController.goals](../../backend/app/Http/Controllers/Api/LearningController.php)                             | auth; student; throttle:30,1     |
| GET    | `/api/student/guardian-invitations`                     | [GuardianInvitationController.studentIndex](../../backend/app/Http/Controllers/Api/GuardianInvitationController.php)  | auth; student; no route throttle |
| PUT    | `/api/student/guardian-invitations/{invitation}`        | [GuardianInvitationController.replace](../../backend/app/Http/Controllers/Api/GuardianInvitationController.php)       | auth; student; throttle:3,10     |
| POST   | `/api/student/guardian-invitations/{invitation}/resend` | [GuardianInvitationController.resend](../../backend/app/Http/Controllers/Api/GuardianInvitationController.php)        | auth; student; throttle:3,10     |
| POST   | `/api/student/link-code`                                | [FamilyLinkController.createCode](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)                    | auth; student; throttle:5,10     |
| GET    | `/api/student/link-requests`                            | [FamilyLinkController.studentRequests](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)               | auth; student; no route throttle |
| POST   | `/api/student/link-requests/{link}/{decision}`          | [FamilyLinkController.decide](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)                        | auth; student; throttle:10,1     |
| DELETE | `/api/student/links/{link}`                             | [FamilyLinkController.unlink](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)                        | auth; student; throttle:10,1     |
| GET    | `/api/student/onboarding`                               | [StudentOnboardingController.show](../../backend/app/Http/Controllers/Api/StudentOnboardingController.php)            | auth; student; no route throttle |
| POST   | `/api/student/onboarding/placement`                     | [StudentOnboardingController.submitPlacement](../../backend/app/Http/Controllers/Api/StudentOnboardingController.php) | auth; student; throttle:10,1     |
| PUT    | `/api/student/onboarding/preferences`                   | [StudentOnboardingController.update](../../backend/app/Http/Controllers/Api/StudentOnboardingController.php)          | auth; student; throttle:20,1     |
| POST   | `/api/student/onboarding/skip`                          | [StudentOnboardingController.skip](../../backend/app/Http/Controllers/Api/StudentOnboardingController.php)            | auth; student; throttle:10,1     |
| PUT    | `/api/student/onboarding/tour`                          | [StudentOnboardingController.dismissTour](../../backend/app/Http/Controllers/Api/StudentOnboardingController.php)     | auth; student; throttle:20,1     |
| GET    | `/api/student/planner`                                  | [LearningController.planner](../../backend/app/Http/Controllers/Api/LearningController.php)                           | auth; student; no route throttle |
| PUT    | `/api/student/planner/leaderboard`                      | [LearningController.leaderboardPreference](../../backend/app/Http/Controllers/Api/LearningController.php)             | auth; student; throttle:10,1     |

## Parent API

| Method | Registered path                                            | Handler source                                                                                                   | Access and route limits         |
| ------ | ---------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- | ------------------------------- |
| GET    | `/api/parent/guardian-invitations`                         | [FamilyLinkController.guardianInvitations](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)      | auth; parent; no route throttle |
| POST   | `/api/parent/guardian-invitations/{invitation}/{decision}` | [FamilyLinkController.decideGuardianInvitation](../../backend/app/Http/Controllers/Api/FamilyLinkController.php) | auth; parent; throttle:10,1     |
| POST   | `/api/parent/link-code`                                    | [FamilyLinkController.redeem](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)                   | auth; parent; throttle:5,10     |
| GET    | `/api/parent/link-requests`                                | [FamilyLinkController.parentRequests](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)           | auth; parent; no route throttle |
| DELETE | `/api/parent/links/{link}`                                 | [FamilyLinkController.unlink](../../backend/app/Http/Controllers/Api/FamilyLinkController.php)                   | auth; parent; throttle:10,1     |
| GET    | `/api/parent/students`                                     | [ParentStudentController.index](../../backend/app/Http/Controllers/Api/ParentStudentController.php)              | auth; parent; no route throttle |
| GET    | `/api/parent/students/{student}`                           | [ParentStudentController.show](../../backend/app/Http/Controllers/Api/ParentStudentController.php)               | auth; parent; no route throttle |
| GET    | `/api/parent/students/{student}/assignments`               | [ParentStudentController.assignments](../../backend/app/Http/Controllers/Api/ParentStudentController.php)        | auth; parent; no route throttle |
| GET    | `/api/parent/students/{student}/attendance`                | [ParentStudentController.attendance](../../backend/app/Http/Controllers/Api/ParentStudentController.php)         | auth; parent; no route throttle |

## Teacher API

| Method | Registered path                                                             | Handler source                                                                                                          | Access and route limits          |
| ------ | --------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- | -------------------------------- |
| GET    | `/api/teacher/courses`                                                      | [TeacherWorkspaceController.courses](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)             | auth; teacher; no route throttle |
| GET    | `/api/teacher/courses/{course}`                                             | [TeacherWorkspaceController.show](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)                | auth; teacher; no route throttle |
| GET    | `/api/teacher/courses/{course}/analytics`                                   | [TeacherWorkspaceController.analytics](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)           | auth; teacher; no route throttle |
| GET    | `/api/teacher/courses/{course}/assignments`                                 | [TeacherWorkspaceController.assignments](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)         | auth; teacher; no route throttle |
| GET    | `/api/teacher/courses/{course}/assignments/submissions`                     | [TeacherWorkspaceController.submissions](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)         | auth; teacher; no route throttle |
| GET    | `/api/teacher/courses/{course}/assignments/submissions/{submission}/file`   | [TeacherWorkspaceController.submissionFile](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)      | auth; teacher; throttle:60,1     |
| PATCH  | `/api/teacher/courses/{course}/assignments/submissions/{submission}/grade`  | [TeacherWorkspaceController.gradeSubmission](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)     | auth; teacher; throttle:60,1     |
| PATCH  | `/api/teacher/courses/{course}/assignments/submissions/{submission}/return` | [TeacherWorkspaceController.returnSubmission](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)    | auth; teacher; throttle:60,1     |
| PUT    | `/api/teacher/courses/{course}/assignments/{assignment}`                    | [TeacherWorkspaceController.updateAssignment](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)    | auth; teacher; throttle:60,1     |
| PATCH  | `/api/teacher/courses/{course}/attempts/{attempt}/review`                   | [TeacherWorkspaceController.reviewAttempt](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)       | auth; teacher; throttle:60,1     |
| GET    | `/api/teacher/courses/{course}/gradebook`                                   | [TeacherWorkspaceController.gradebook](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)           | auth; teacher; no route throttle |
| GET    | `/api/teacher/courses/{course}/gradebook/export`                            | [TeacherWorkspaceController.exportGradebook](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)     | auth; teacher; no route throttle |
| POST   | `/api/teacher/courses/{course}/lessons/{lesson}/assignments`                | [TeacherWorkspaceController.createAssignment](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)    | auth; teacher; throttle:60,1     |
| POST   | `/api/teacher/courses/{course}/lessons/{lesson}/comments/{comment}/reply`   | [TeacherWorkspaceController.replyToQuestion](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)     | auth; teacher; throttle:120,1    |
| GET    | `/api/teacher/courses/{course}/outcomes`                                    | [TeacherWorkspaceController.outcomes](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)            | auth; teacher; no route throttle |
| POST   | `/api/teacher/courses/{course}/sessions`                                    | [LiveSessionController.store](../../backend/app/Http/Controllers/Api/LiveSessionController.php)                         | auth; teacher; throttle:30,1     |
| GET    | `/api/teacher/courses/{course}/sessions/{session}/attendance`               | [LiveSessionController.attendance](../../backend/app/Http/Controllers/Api/LiveSessionController.php)                    | auth; teacher; no route throttle |
| POST   | `/api/teacher/courses/{course}/sessions/{session}/attendance`               | [LiveSessionController.markAttendance](../../backend/app/Http/Controllers/Api/LiveSessionController.php)                | auth; teacher; throttle:120,1    |
| PATCH  | `/api/teacher/courses/{course}/sessions/{session}/recording`                | [LiveSessionController.attachRecording](../../backend/app/Http/Controllers/Api/LiveSessionController.php)               | auth; teacher; throttle:30,1     |
| POST   | `/api/teacher/courses/{course}/students/{student}/guardian-escalation`      | [TeacherWorkspaceController.escalateToGuardians](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php) | auth; teacher; throttle:20,1     |
| GET    | `/api/teacher/questions`                                                    | [TeacherWorkspaceController.questions](../../backend/app/Http/Controllers/Api/TeacherWorkspaceController.php)           | auth; teacher; no route throttle |

## Administrative API

| Method | Registered path                                               | Handler source                                                                                                              | Access and route limits                 |
| ------ | ------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- | --------------------------------------- |
| GET    | `/api/admin/audit-logs`                                       | [AdminDashboardController.auditLogs](../../backend/app/Http/Controllers/Api/AdminDashboardController.php)                   | auth; admin.api; no route throttle      |
| GET    | `/api/admin/cohorts`                                          | [AdminCohortController.index](../../backend/app/Http/Controllers/Api/AdminCohortController.php)                             | auth; admin.api; no route throttle      |
| POST   | `/api/admin/cohorts`                                          | [AdminCohortController.store](../../backend/app/Http/Controllers/Api/AdminCohortController.php)                             | auth; admin.api; no route throttle      |
| POST   | `/api/admin/cohorts/{cohort}/students`                        | [AdminCohortController.addStudent](../../backend/app/Http/Controllers/Api/AdminCohortController.php)                        | auth; admin.api; no route throttle      |
| GET    | `/api/admin/comment-reports`                                  | [LessonCommentReportController.index](../../backend/app/Http/Controllers/Api/LessonCommentReportController.php)             | auth; content.manage; no route throttle |
| PATCH  | `/api/admin/comment-reports/{report}`                         | [LessonCommentReportController.update](../../backend/app/Http/Controllers/Api/LessonCommentReportController.php)            | auth; content.manage; no route throttle |
| GET    | `/api/admin/courses`                                          | [AdminCourseController.index](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                             | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses`                                          | [AdminCourseController.store](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                             | auth; admin.api; no route throttle      |
| GET    | `/api/admin/courses/{course}`                                 | [AdminCourseController.show](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                              | auth; admin.api; no route throttle      |
| PATCH  | `/api/admin/courses/{course}`                                 | [AdminCourseController.update](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                            | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/archive`                         | [AdminCourseController.archive](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                           | auth; admin.api; no route throttle      |
| GET    | `/api/admin/courses/{course}/assessment`                      | [AdminAssessmentController.show](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)                      | auth; admin.api; no route throttle      |
| PUT    | `/api/admin/courses/{course}/assessment`                      | [AdminAssessmentController.save](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)                      | auth; admin.api; no route throttle      |
| GET    | `/api/admin/courses/{course}/assessment/attempts`             | [AdminAssessmentController.attempts](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)                  | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/assessment/publish`              | [AdminAssessmentController.publish](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)                   | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/assessment/questions`            | [AdminAssessmentController.addQuestion](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)               | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/assessment/questions/reorder`    | [AdminAssessmentController.reorder](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)                   | auth; admin.api; no route throttle      |
| PATCH  | `/api/admin/courses/{course}/assessment/questions/{question}` | [AdminAssessmentController.updateQuestion](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)            | auth; admin.api; no route throttle      |
| DELETE | `/api/admin/courses/{course}/assessment/questions/{question}` | [AdminAssessmentController.deleteQuestion](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)            | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/assessment/unpublish`            | [AdminAssessmentController.unpublish](../../backend/app/Http/Controllers/Api/AdminAssessmentController.php)                 | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/lessons`                         | [AdminLessonController.store](../../backend/app/Http/Controllers/Api/AdminLessonController.php)                             | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/lessons/reorder`                 | [AdminLessonController.reorder](../../backend/app/Http/Controllers/Api/AdminLessonController.php)                           | auth; admin.api; no route throttle      |
| PATCH  | `/api/admin/courses/{course}/lessons/{lesson}`                | [AdminLessonController.update](../../backend/app/Http/Controllers/Api/AdminLessonController.php)                            | auth; admin.api; no route throttle      |
| DELETE | `/api/admin/courses/{course}/lessons/{lesson}`                | [AdminLessonController.destroy](../../backend/app/Http/Controllers/Api/AdminLessonController.php)                           | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/lessons/{lesson}/media`          | [AdminMediaController.store](../../backend/app/Http/Controllers/Api/AdminMediaController.php)                               | auth; admin.api; no route throttle      |
| DELETE | `/api/admin/courses/{course}/lessons/{lesson}/media/{media}`  | [AdminMediaController.destroy](../../backend/app/Http/Controllers/Api/AdminMediaController.php)                             | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/prerequisites`                   | [AdminPrerequisiteController.store](../../backend/app/Http/Controllers/Api/AdminPrerequisiteController.php)                 | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/publish`                         | [AdminCourseController.publish](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                           | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/restore`                         | [AdminCourseController.restore](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                           | auth; admin.api; no route throttle      |
| POST   | `/api/admin/courses/{course}/unpublish`                       | [AdminCourseController.unpublish](../../backend/app/Http/Controllers/Api/AdminCourseController.php)                         | auth; admin.api; no route throttle      |
| DELETE | `/api/admin/lesson-prerequisites/{prerequisite}`              | [AdminLessonPrerequisiteController.destroy](../../backend/app/Http/Controllers/Api/AdminLessonPrerequisiteController.php)   | auth; admin.api; no route throttle      |
| POST   | `/api/admin/lessons/{lesson}/prerequisites`                   | [AdminLessonPrerequisiteController.store](../../backend/app/Http/Controllers/Api/AdminLessonPrerequisiteController.php)     | auth; admin.api; no route throttle      |
| GET    | `/api/admin/overview`                                         | [AdminDashboardController.overview](../../backend/app/Http/Controllers/Api/AdminDashboardController.php)                    | auth; admin.api; no route throttle      |
| POST   | `/api/admin/parent-student-links`                             | [AdminUserController.link](../../backend/app/Http/Controllers/Api/AdminUserController.php)                                  | auth; admin.api; no route throttle      |
| DELETE | `/api/admin/parent-student-links/{parent}/{student}`          | [AdminUserController.unlink](../../backend/app/Http/Controllers/Api/AdminUserController.php)                                | auth; admin.api; no route throttle      |
| DELETE | `/api/admin/prerequisites/{prerequisite}`                     | [AdminPrerequisiteController.destroy](../../backend/app/Http/Controllers/Api/AdminPrerequisiteController.php)               | auth; admin.api; no route throttle      |
| POST   | `/api/admin/trainings/{training}/prerequisites`               | [AdminTrainingPrerequisiteController.store](../../backend/app/Http/Controllers/Api/AdminTrainingPrerequisiteController.php) | auth; admin.api; no route throttle      |
| GET    | `/api/admin/users`                                            | [AdminUserController.index](../../backend/app/Http/Controllers/Api/AdminUserController.php)                                 | auth; admin.api; no route throttle      |
| GET    | `/api/admin/users/{user}`                                     | [AdminUserController.show](../../backend/app/Http/Controllers/Api/AdminUserController.php)                                  | auth; admin.api; no route throttle      |
| POST   | `/api/admin/users/{user}/activate`                            | [AdminUserController.activate](../../backend/app/Http/Controllers/Api/AdminUserController.php)                              | auth; admin.api; no route throttle      |
| POST   | `/api/admin/users/{user}/deactivate`                          | [AdminUserController.deactivate](../../backend/app/Http/Controllers/Api/AdminUserController.php)                            | auth; admin.api; no route throttle      |

## Source and usage

Source of truth: [API route definitions](../../backend/routes/api.php) and [bootstrap middleware](../../backend/bootstrap/app.php). See the [API integration plan](API_INTEGRATION_PLAN.md) for actual payload/envelope differences and the [backend gaps](BACKEND_GAPS.md) for capabilities that have no registered route. There is no registered `/api/v1`, refresh-token, or push-device registration route in this inventory.
