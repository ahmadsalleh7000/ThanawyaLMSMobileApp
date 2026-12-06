import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/certificate.dart';

final class ApiCertificateRepository implements CertificateRepository {
  const ApiCertificateRepository(this._dio);
  final Dio _dio;

  @override
  Future<List<Certificate>> mine() => apiCall(() async {
    final response = await _dio.get<Object?>('me/certificates');
    return jsonMaps(
      jsonMap(response.data)['data'],
    ).map(parseCertificate).whereType<Certificate>().toList();
  });
}

Certificate? parseCertificate(Map<String, Object?> json) {
  final id = jsonString(json['id']);
  final issued = jsonDate(json['issuedAt']);
  if (id == null || issued == null) return null;
  return Certificate(
    id: id,
    courseId: jsonString(json['courseId']) ?? '',
    course: jsonString(json['course']) ?? '',
    courseEn: jsonString(json['courseEn']),
    issuedAt: issued,
    verificationUrl: jsonString(json['verificationUrl']),
  );
}
