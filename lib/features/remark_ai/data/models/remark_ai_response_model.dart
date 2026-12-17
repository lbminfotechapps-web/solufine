import '../../domain/entities/remark_ai_entity.dart';

class RemarkAiResponseModel extends RemarkAiEntity {

  const RemarkAiResponseModel({
    required super.text,
  });

  factory RemarkAiResponseModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final value = json['text'];

    if (value is! String || value.trim().isEmpty) {
      throw const FormatException(
        'Invalid AI remark response.',
      );
    }

    return RemarkAiResponseModel(
      text: value.trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
    };
  }
}