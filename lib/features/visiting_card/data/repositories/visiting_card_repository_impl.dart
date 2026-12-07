// import '../../domain/entities/visiting_card_entity.dart';
// import '../../domain/repositories/visiting_card_repository.dart';
// import '../datasources/visiting_card_local_data_source.dart';
// import '../utils/visiting_card_parser.dart';

// class VisitingCardRepositoryImpl
//     implements VisitingCardRepository {

//   final VisitingCardLocalDataSource dataSource;
//   final VisitingCardParser parser;

//   VisitingCardRepositoryImpl({
//     required this.dataSource,
//     required this.parser,
//   });

//   @override
//   Future<VisitingCardEntity> scanCard(
//     String imagePath,
//   ) async {

//     final rawText = await dataSource.extractText(
//       imagePath,
//     );

//     return parser.parse(rawText.primary, fallbackText: rawText.fallback);
//   }
// }


import 'package:flutter/foundation.dart';

import '../../domain/entities/visiting_card_entity.dart';

import '../../domain/repositories/visiting_card_repository.dart';

import '../datasources/visiting_card_local_data_source.dart';

import '../datasources/visiting_card_remote_data_source.dart';

import '../datasources/visiting_card_cache.dart';

class VisitingCardRepositoryImpl
    implements VisitingCardRepository {

  final VisitingCardLocalDataSource dataSource;

  final VisitingCardRemoteDataSource remoteDataSource;

  final VisitingCardCache cache;

  final bool enableLocalOcr;

  VisitingCardRepositoryImpl({
    required this.dataSource,
    required this.remoteDataSource,
    required this.cache,
    this.enableLocalOcr = false,
  });

  // ==========================================================
  // SCAN VISITING CARD
  // ==========================================================

  @override
  Future<VisitingCardEntity> scanCard(
    String imagePath,
  ) async {

    debugPrint('================================');
    debugPrint('VISITING CARD REPOSITORY STARTED');
    debugPrint('================================');

    final hash = await cache.generateHash(
      imagePath,
    );

    // ========================================================
    // CHECK VERIFIED CACHE
    // ========================================================

    final cachedCard = cache.getCard(hash);

    if (cachedCard != null) {

      debugPrint(
        'USING VERIFIED VISITING CARD CACHE',
      );

      return cachedCard;
    }

    VisitingCardOcrText ocrText = (
      primary: '',
      fallback: '',
    );

    // ========================================================
    // OPTIONAL GOOGLE ML KIT OCR
    // ========================================================

    if (enableLocalOcr) {

      try {

        debugPrint('LOCAL OCR STARTED');

        ocrText = await dataSource.extractText(
          imagePath,
        );

        debugPrint('LOCAL OCR SUCCESS');

      } catch (e) {

        debugPrint(
          'LOCAL OCR FAILED: $e',
        );

        // Continue using original image.
      }

    } else {

      debugPrint('LOCAL OCR SKIPPED');
    }

    // ========================================================
    // DIRECT OPENAI IMAGE ANALYSIS
    // ========================================================

    debugPrint('DIRECT OPENAI SCAN STARTED');

    final result = await remoteDataSource.scanCard(

      imagePath: imagePath,

      ocrText: ocrText,
    );

    debugPrint('DIRECT OPENAI SCAN SUCCESS');

    // No manual VisitingCardParser required.

    return result;
  }

  // ==========================================================
  // SAVE USER VERIFIED RESULT
  // ==========================================================

  @override
  Future<void> saveVerifiedCard(
    String imagePath,
    VisitingCardEntity card,
  ) async {

    if (
      !card.detected ||
      card.requiresReview ||
      card.uncertainFields.isNotEmpty
    ) {

      throw Exception(
        'Please verify visiting card details first.',
      );
    }

    final hash = await cache.generateHash(
      imagePath,
    );

    cache.saveCard(
      hash,
      card,
    );

    debugPrint(
      'VERIFIED VISITING CARD SAVED',
    );
  }
}
