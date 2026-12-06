final class Certificate {
  const Certificate({
    required this.id,
    required this.courseId,
    required this.course,
    required this.issuedAt,
    this.courseEn,
    this.verificationUrl,
  });

  /// Public verification id printed on the certificate.
  final String id;
  final String courseId;
  final String course;
  final String? courseEn;
  final DateTime issuedAt;
  final String? verificationUrl;
}

abstract interface class CertificateRepository {
  /// Valid (non-revoked) certificates of the signed-in student.
  Future<List<Certificate>> mine();
}
