// import 'dart:io';

// import 'package:flutter/foundation.dart';

// import 'package:google_mlkit_text_recognition/'
//     'google_mlkit_text_recognition.dart';

// // ============================================================
// // ABSTRACT DATA SOURCE
// // ============================================================

// typedef VisitingCardOcrText = ({String primary, String fallback});

// abstract class VisitingCardLocalDataSource {
//   Future<VisitingCardOcrText> extractText(String imagePath);
// }

// // ============================================================
// // DATA SOURCE IMPLEMENTATION
// // ============================================================

// class VisitingCardLocalDataSourceImpl
//     implements VisitingCardLocalDataSource {

//   // Set true only after adding the Android Gradle dependency.
//   static const bool enableDevanagari = true;

//   // ==========================================================
//   // RECOGNIZE TEXT
//   // ==========================================================

//   Future<String> _recognize(
//     InputImage image,
//     TextRecognitionScript script,
//   ) async {

//     final TextRecognizer recognizer = TextRecognizer(
//       script: script,
//     );

//     try {

//       debugPrint('================================');
//       debugPrint('OCR STARTED');
//       debugPrint('SCRIPT: $script');
//       debugPrint('================================');

//       final RecognizedText result =
//           await recognizer.processImage(image);

//       debugPrint('OCR SUCCESS: $script');
//       debugPrint('TOTAL BLOCKS: ${result.blocks.length}');
//       debugPrint('TEXT LENGTH: ${result.text.length}');

//       return result.text.trim();

//     } catch (e, stackTrace) {

//       debugPrint('OCR ERROR: $script');
//       debugPrint('ERROR: $e');
//       debugPrint('$stackTrace');

//       rethrow;

//     } finally {

//       try {
//         await recognizer.close();
//       } catch (e) {
//         debugPrint('OCR CLOSE ERROR: $e');
//       }
//     }
//   }

//   // ==========================================================
//   // NORMALIZE TEXT
//   // ==========================================================

//   String _normalizeText(String value) {

//     const devanagariDigits = '०१२३४५६७८९';
//     const englishDigits = '0123456789';

//     String result = value;

//     // Convert Marathi/Hindi numbers into English numbers.
//     for (int i = 0; i < devanagariDigits.length; i++) {
//       result = result.replaceAll(
//         devanagariDigits[i],
//         englishDigits[i],
//       );
//     }

//     return result
//         .replaceAll('\u200B', '')
//         .replaceAll('\uFEFF', '')
//         .replaceAll(RegExp(r'[ \t]+'), ' ')
//         .trim();
//   }

//   // ==========================================================
//   // ADD RECOGNIZED LINES
//   // ==========================================================

//   void _addLines(
//     Set<String> lines,
//     String text,
//   ) {

//     for (final line in text.split('\n')) {

//       final normalized = _normalizeText(line);

//       if (normalized.isNotEmpty) {
//         lines.add(normalized);
//       }
//     }
//   }

//   // ==========================================================
//   // CHECK DEVANAGARI CHARACTERS
//   // ==========================================================

//   bool _containsDevanagari(String text) {

//     return RegExp(
//       r'[\u0900-\u097F]',
//     ).hasMatch(text);
//   }

//   // ==========================================================
//   // EXTRACT VISITING CARD TEXT
//   // ==========================================================

//   @override
//   Future<VisitingCardOcrText> extractText(String imagePath) async {

//     debugPrint('================================');
//     debugPrint('VISITING CARD OCR STARTED');
//     debugPrint('================================');

//     // --------------------------------------------------------
//     // VALIDATE IMAGE PATH
//     // --------------------------------------------------------

//     if (imagePath.trim().isEmpty) {
//       throw Exception('Invalid visiting card image path.');
//     }

//     final File file = File(imagePath);

//     if (!await file.exists()) {
//       throw Exception('Visiting card image not found.');
//     }

//     final int imageSize = await file.length();

//     if (imageSize == 0) {
//       throw Exception('Visiting card image is empty.');
//     }

//     debugPrint('IMAGE PATH: $imagePath');
//     debugPrint('IMAGE SIZE: $imageSize bytes');

//     // --------------------------------------------------------
//     // CREATE INPUT IMAGE
//     // --------------------------------------------------------

//     final InputImage inputImage =
//         InputImage.fromFilePath(imagePath);

//     final Set<String> lines = <String>{};

//     bool recognitionFailed = false;
//     final fallbackLines = <String>{};

//     // ========================================================
//     // ENGLISH OCR
//     // ========================================================

//     try {

//       final String latinText = await _recognize(
//         inputImage,
//         TextRecognitionScript.latin,
//       );

//       _addLines(lines, latinText);

//     } catch (e) {

//       recognitionFailed = true;

//       debugPrint('ENGLISH OCR FAILED: $e');
//     }

//     // ========================================================
//     // MARATHI AND HINDI OCR
//     // ========================================================

//     if (Platform.isAndroid && enableDevanagari) {

//       try {

//         final String devanagariText = await _recognize(
//           inputImage,
//           TextRecognitionScript.devanagiri,
//         );

//         if (_containsDevanagari(devanagariText) || lines.isEmpty) {
//           fallbackLines.addAll(lines);
//           lines.clear();
//           _addLines(lines, devanagariText);
//           fallbackLines.removeAll(lines);
//         }

//       } catch (e) {

//         recognitionFailed = true;

//         debugPrint('DEVANAGARI OCR FAILED: $e');

//         // Preserve English OCR result if available.
//       }

//     } else {

//       debugPrint('DEVANAGARI OCR SKIPPED');
//     }

//     // ========================================================
//     // FINAL RESULT
//     // ========================================================

//     final String result = lines.join('\n').trim();

//     if (result.isEmpty) {

//       if (recognitionFailed) {
//         throw Exception(
//           'Text recognition failed. Please check OCR configuration '
//           'and scan again.',
//         );
//       }

//       throw Exception(
//         'No text detected. Please capture a clear visiting card.',
//       );
//     }

//     debugPrint('================================');
//     debugPrint('VISITING CARD OCR SUCCESS');
//     debugPrint('TOTAL EXTRACTED LINES: ${lines.length}');
//     debugPrint('TOTAL CHARACTERS: ${result.length}');
//     debugPrint('================================');

//     return (primary: result, fallback: fallbackLines.join('\n'));
//   }
// }


import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:google_mlkit_text_recognition/'
    'google_mlkit_text_recognition.dart';

typedef VisitingCardOcrText = ({
  String primary,
  String fallback,
});

abstract class VisitingCardLocalDataSource {
  Future<VisitingCardOcrText> extractText(
    String imagePath,
  );
}

class VisitingCardLocalDataSourceImpl
    implements VisitingCardLocalDataSource {

  static const bool enableDevanagari = true;

  Future<String> _recognize(
    InputImage image,
    TextRecognitionScript script,
  ) async {

    final recognizer = TextRecognizer(
      script: script,
    );

    try {

      final result =
          await recognizer.processImage(image);

      debugPrint(
        'OCR SUCCESS: $script',
      );

      debugPrint(
        'OCR BLOCKS: ${result.blocks.length}',
      );

      // Preserve OCR reading order.
      return result.text.trim();

    } finally {

      await recognizer.close();
    }
  }

  @override
  Future<VisitingCardOcrText> extractText(
    String imagePath,
  ) async {

    if (imagePath.trim().isEmpty) {
      throw Exception('Invalid image path.');
    }

    final file = File(imagePath);

    if (!await file.exists()) {
      throw Exception('Visiting card image not found.');
    }

    if (await file.length() == 0) {
      throw Exception('Image is empty.');
    }

    final inputImage =
        InputImage.fromFilePath(imagePath);

    String latinText = '';
    String devanagariText = '';

    // ============================================
    // LATIN OCR
    // ============================================

    try {

      latinText = await _recognize(
        inputImage,
        TextRecognitionScript.latin,
      );

    } catch (e) {

      debugPrint('LATIN OCR FAILED: $e');
    }

    // ============================================
    // HINDI / MARATHI OCR
    // ============================================

    if (Platform.isAndroid && enableDevanagari) {

      try {

        devanagariText = await _recognize(
          inputImage,
          TextRecognitionScript.devanagiri,
        );

      } catch (e) {

        debugPrint('DEVANAGARI OCR FAILED: $e');
      }
    }

    // Do not merge conflicting OCR results.
    // Do not remove duplicate lines.
    // Do not classify names or addresses here.

    return (
      primary: latinText,
      fallback: devanagariText,
    );
  }
}