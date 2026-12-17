import 'package:equatable/equatable.dart';

enum RemarkAiStatus {
  initial,
  loading,
  success,
  failure,
}

class RemarkAiState extends Equatable {
  final RemarkAiStatus status;
  final String generatedRemark;
  final String errorMessage;

  const RemarkAiState({
    this.status = RemarkAiStatus.initial,
    this.generatedRemark = '',
    this.errorMessage = '',
  });

  RemarkAiState copyWith({
    RemarkAiStatus? status,
    String? generatedRemark,
    String? errorMessage,
  }) {
    return RemarkAiState(
      status: status ?? this.status,
      generatedRemark:
          generatedRemark ?? this.generatedRemark,
      errorMessage:
          errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        generatedRemark,
        errorMessage,
      ];
}