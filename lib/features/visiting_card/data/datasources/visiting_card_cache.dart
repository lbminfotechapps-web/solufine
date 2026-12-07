import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../domain/entities/visiting_card_entity.dart';

class VisitingCardCache {

  final Map<String, VisitingCardEntity> _cache = {};

  Future<String> generateHash(
    String imagePath,
  ) async {

    final bytes =
        await File(imagePath).readAsBytes();

    return sha256.convert(bytes).toString();
  }

  VisitingCardEntity? getCard(
    String hash,
  ) {
    return _cache[hash];
  }

  void saveCard(
    String hash,
    VisitingCardEntity card,
  ) {
    _cache[hash] = card;
  }

  void clear() {
    _cache.clear();
  }
}