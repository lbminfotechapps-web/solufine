enum VoiceGender {
  male,
  female,
  neutral,
  unknown,
}

class VoiceProfile {
  final String id;

  final String name;

  final String providerId;

  final String locale;

  final VoiceGender gender;

  final double speechRate;

  final double pitch;

  final double volume;

  final bool requiresInternet;

  final bool isNeural;

  const VoiceProfile({
    required this.id,
    required this.name,
    required this.providerId,
    required this.locale,
    this.gender = VoiceGender.unknown,
    this.speechRate = 0.55,
    this.pitch = 1.0,
    this.volume = 1.0,
    this.requiresInternet = false,
    this.isNeural = false,
  });

  VoiceProfile copyWith({
    String? id,
    String? name,
    String? providerId,
    String? locale,
    VoiceGender? gender,
    double? speechRate,
    double? pitch,
    double? volume,
    bool? requiresInternet,
    bool? isNeural,
  }) {
    return VoiceProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      providerId: providerId ?? this.providerId,
      locale: locale ?? this.locale,
      gender: gender ?? this.gender,
      speechRate: speechRate ?? this.speechRate,
      pitch: pitch ?? this.pitch,
      volume: volume ?? this.volume,
      requiresInternet:
          requiresInternet ?? this.requiresInternet,
      isNeural: isNeural ?? this.isNeural,
    );
  }
}