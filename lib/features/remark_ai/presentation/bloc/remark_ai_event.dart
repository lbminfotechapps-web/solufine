import 'package:equatable/equatable.dart';

import '../../domain/entities/remark_ai_request_entity.dart';

abstract class RemarkAiEvent extends Equatable {
  const RemarkAiEvent();

  @override
  List<Object?> get props => [];
}

class GenerateRemarkAiEvent extends RemarkAiEvent {
  final String text;
  final RemarkAiAction action;
  final String? targetLanguage;
  final int maxLength;

  const GenerateRemarkAiEvent({
    required this.text,
    required this.action,
    this.targetLanguage,
    this.maxLength = 1000,
  });

  @override
  List<Object?> get props => [
        text,
        action,
        targetLanguage,
        maxLength,
      ];
}

class ResetRemarkAiEvent extends RemarkAiEvent {
  const ResetRemarkAiEvent();
}