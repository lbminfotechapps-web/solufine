enum VoiceLanguage {
  english('en-IN', 'English'),
  hindi('hi-IN', 'हिंदी'),
  marathi('mr-IN', 'मराठी');

  final String locale;
  final String displayName;

  const VoiceLanguage(
    this.locale,
    this.displayName,
  );
}