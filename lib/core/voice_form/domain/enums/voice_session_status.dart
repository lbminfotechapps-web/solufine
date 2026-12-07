enum VoiceAnswerStatus {
  pending,
  valid,
  invalid,
  skipped,
  unresolved,
  ambiguous,
  noSpeech,
  awaitingConfirmation,
  serviceUnavailable,
}

enum VoiceAnswerSource {
  none,
  local,
  ai,
  manual,
}