import '../entities/remark_ai_entity.dart';
import '../entities/remark_ai_request_entity.dart';

abstract class RemarkAiRepository {
  Future<RemarkAiEntity> generateRemark(
    RemarkAiRequestEntity request,
  );
}

class RemarkAiException implements Exception {
  final String message;

  const RemarkAiException(this.message);

  @override
  String toString() => message;
}