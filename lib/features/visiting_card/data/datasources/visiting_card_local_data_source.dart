import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:google_mlkit_text_recognition/'
    'google_mlkit_text_recognition.dart';

// ============================================================
// ABSTRACT DATA SOURCE
// ============================================================

abstract class VisitingCardLocalDataSource {
  Future<String> extractText(String imagePath);
}

// ============================================================
// DATA SOURCE IMPLEMENTATION
// ============================================================

class VisitingCardLocalDataSourceImpl
    implements VisitingCardLocalDataSource {

  // Set true only after adding the Android Gradle dependency.
  static const bool enableDevanagari = true;

  // ==========================================================
  // RECOGNIZE TEXT
  // ==========================================================

  Future<String> _recognize(
    InputImage image,
    TextRecognitionScript script,
  ) async {

    final TextRecognizer recognizer = TextRecognizer(
      script: script,
    );

    try {

      debugPrint('================================');
      debugPrint('OCR STARTED');
      debugPrint('SCRIPT: $script');
      debugPrint('================================');

      final RecognizedText result =
          await recognizer.processImage(image);

      debugPrint('OCR SUCCESS: $script');
      debugPrint('TOTAL BLOCKS: ${result.blocks.length}');
      debugPrint('TEXT LENGTH: ${result.text.length}');

      return result.text.trim();

    } catch (e, stackTrace) {

      debugPrint('OCR ERROR: $script');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');

      rethrow;

    } finally {

      try {
        await recognizer.close();
      } catch (e) {
        debugPrint('OCR CLOSE ERROR: $e');
      }
    }
  }

  // ==========================================================
  // NORMALIZE TEXT
  // ==========================================================

  String _normalizeText(String value) {

    const devanagariDigits = '०१२३४५६७८९';
    const englishDigits = '0123456789';

    String result = value;

    // Convert Marathi/Hindi numbers into English numbers.
    for (int i = 0; i < devanagariDigits.length; i++) {
      result = result.replaceAll(
        devanagariDigits[i],
        englishDigits[i],
      );
    }

    return result
        .replaceAll('\u200B', '')
        .replaceAll('\uFEFF', '')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .trim();
  }

  // ==========================================================
  // ADD RECOGNIZED LINES
  // ==========================================================

  void _addLines(
    Set<String> lines,
    String text,
  ) {

    for (final line in text.split('\n')) {

      final normalized = _normalizeText(line);

      if (normalized.isNotEmpty) {
        lines.add(normalized);
      }
    }
  }

  // ==========================================================
  // CHECK DEVANAGARI CHARACTERS
  // ==========================================================

  bool _containsDevanagari(String text) {

    return RegExp(
      r'[\u0900-\u097F]',
    ).hasMatch(text);
  }

  // ==========================================================
  // EXTRACT VISITING CARD TEXT
  // ==========================================================

  @override
  Future<String> extractText(String imagePath) async {

    debugPrint('================================');
    debugPrint('VISITING CARD OCR STARTED');
    debugPrint('================================');

    // --------------------------------------------------------
    // VALIDATE IMAGE PATH
    // --------------------------------------------------------

    if (imagePath.trim().isEmpty) {
      throw Exception('Invalid visiting card image path.');
    }

    final File file = File(imagePath);

    if (!await file.exists()) {
      throw Exception('Visiting card image not found.');
    }

    final int imageSize = await file.length();

    if (imageSize == 0) {
      throw Exception('Visiting card image is empty.');
    }

    debugPrint('IMAGE PATH: $imagePath');
    debugPrint('IMAGE SIZE: $imageSize bytes');

    // --------------------------------------------------------
    // CREATE INPUT IMAGE
    // --------------------------------------------------------

    final InputImage inputImage =
        InputImage.fromFilePath(imagePath);

    final Set<String> lines = <String>{};

    bool recognitionFailed = false;

    // ========================================================
    // ENGLISH OCR
    // ========================================================

    try {

      final String latinText = await _recognize(
        inputImage,
        TextRecognitionScript.latin,
      );

      _addLines(lines, latinText);

    } catch (e) {

      recognitionFailed = true;

      debugPrint('ENGLISH OCR FAILED: $e');
    }

    // ========================================================
    // MARATHI AND HINDI OCR
    // ========================================================

    if (Platform.isAndroid && enableDevanagari) {

      try {

        final String devanagariText = await _recognize(
          inputImage,
          TextRecognitionScript.devanagiri,
        );

        for (final line in devanagariText.split('\n')) {

          final String normalized = _normalizeText(line);

          if (normalized.isEmpty) continue;

          // Prefer adding lines containing Hindi/Marathi text.
          // If Latin OCR found nothing, accept all lines.
          if (_containsDevanagari(line) ||
              lines.isEmpty) {

            lines.add(normalized);
          }
        }

      } catch (e) {

        recognitionFailed = true;

        debugPrint('DEVANAGARI OCR FAILED: $e');

        // Preserve English OCR result if available.
      }

    } else {

      debugPrint('DEVANAGARI OCR SKIPPED');
    }

    // ========================================================
    // FINAL RESULT
    // ========================================================

    final String result = lines.join('\n').trim();

    if (result.isEmpty) {

      if (recognitionFailed) {
        throw Exception(
          'Text recognition failed. Please check OCR configuration '
          'and scan again.',
        );
      }

      throw Exception(
        'No text detected. Please capture a clear visiting card.',
      );
    }

    debugPrint('================================');
    debugPrint('VISITING CARD OCR SUCCESS');
    debugPrint('TOTAL EXTRACTED LINES: ${lines.length}');
    debugPrint('TOTAL CHARACTERS: ${result.length}');
    debugPrint('================================');

    return result;
  }
}