class VoiceOption {
  final String id;
  final String label;

  final List<String> aliases;

  final String? description;

  final Map<String, dynamic> metadata;

  const VoiceOption({
    required this.id,
    required this.label,
    this.aliases = const [],
    this.description,
    this.metadata = const {},
  });
}