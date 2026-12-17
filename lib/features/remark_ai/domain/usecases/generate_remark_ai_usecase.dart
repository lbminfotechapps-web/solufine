import 'package:characters/characters.dart';

import '../entities/remark_ai_entity.dart';
import '../entities/remark_ai_request_entity.dart';
import '../repositories/remark_ai_repository.dart';

class GenerateRemarkAiUseCase {
  final RemarkAiRepository repository;

  GenerateRemarkAiUseCase(this.repository);

  Future<RemarkAiEntity> call(
    RemarkAiRequestEntity request,
  ) async {
    if (request.text.trim().isEmpty) {
      throw const RemarkAiException(
        'Please enter a remark.',
      );
    }

    if (request.maxLength <= 0 ||
        request.maxLength > 1000) {
      throw const RemarkAiException(
        'Invalid remark character limit.',
      );
    }

    if (request.text.characters.length >
        request.maxLength) {
      throw RemarkAiException(
        'Maximum ${request.maxLength} characters allowed.',
      );
    }

    if (request.action == RemarkAiAction.translate &&
        (request.targetLanguage == null ||
            request.targetLanguage!.trim().isEmpty)) {
      throw const RemarkAiException(
        'Please select translation language.',
      );
    }

    final result = await repository.generateRemark(request);

    if (result.text.trim().isEmpty) {
      throw const RemarkAiException(
        'AI returned an empty remark.',
      );
    }

    if (result.text.characters.length > request.maxLength) {
      throw RemarkAiException(
        'Generated remark exceeds '
        '${request.maxLength} characters. Please regenerate.',
      );
    }

    return result;
  }
}