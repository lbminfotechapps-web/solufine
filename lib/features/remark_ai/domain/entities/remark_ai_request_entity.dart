enum RemarkAiAction {
  format,
  spelling,
  translate,
}

class RemarkAiRequestEntity {
  final String text;
  final RemarkAiAction action;
  final String? targetLanguage;
  final int maxLength;

  const RemarkAiRequestEntity({
    required this.text,
    required this.action,
    this.targetLanguage,
    this.maxLength = 1000,
  });
}