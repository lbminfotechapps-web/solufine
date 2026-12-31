class PlantDiagnosis {
  final bool isPlant;
  final String name;
  final String confidence;
  final String health;
  final String diagnosis;
  final String aiModel;
  final List<String> treatment;
  final int waterEveryDays;
  final int treatEveryDays;

  const PlantDiagnosis({
    required this.isPlant,
    required this.name,
    required this.confidence,
    required this.health,
    required this.diagnosis,
    required this.aiModel,
    required this.treatment,
    required this.waterEveryDays,
    required this.treatEveryDays,
  });

  factory PlantDiagnosis.fromJson(
    Map<String, dynamic> json,
    String model,
  ) {
    String value(String key, String fallback) {
      final v = json[key];

      return v is String && v.trim().isNotEmpty
          ? v.trim()
          : fallback;
    }

    int days(String key) {
      final n = int.tryParse(json[key].toString()) ?? 0;
      return n >= 1 && n <= 365 ? n : 0;
    }

    if (json['isPlant'] is! bool) {
      throw const FormatException(
        'Missing or invalid isPlant field.',
      );
    }

    final confidence =
        value('confidence', 'low').toLowerCase();

    return PlantDiagnosis(
      isPlant: json['isPlant'] == true,
      name: value('name', 'Unknown plant'),
      confidence:
          ['low', 'medium', 'high'].contains(confidence)
              ? confidence
              : 'low',
      health: value('health', 'Unable to determine'),
      diagnosis: value(
        'diagnosis',
        'Unable to determine from this photo.',
      ),
      aiModel: model.replaceFirst('models/', ''),
      treatment: json['treatment'] is List
          ? (json['treatment'] as List)
              .whereType<String>()
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
      waterEveryDays: days('waterEveryDays'),
      treatEveryDays: days('treatEveryDays'),
    );
  }
}