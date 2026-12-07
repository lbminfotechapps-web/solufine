// import '../entities/visiting_card_entity.dart';
// import '../repositories/visiting_card_repository.dart';

// class ScanVisitingCard {
//   final VisitingCardRepository repository;

//   ScanVisitingCard(this.repository);

//   Future<VisitingCardEntity> call(
//     String imagePath,
//   ) {
//     return repository.scanCard(imagePath);
//   }
// }


import '../entities/visiting_card_entity.dart';

import '../repositories/visiting_card_repository.dart';

class ScanVisitingCard {

  final VisitingCardRepository repository;

  ScanVisitingCard(
    this.repository,
  );

  Future<VisitingCardEntity> call(
    String imagePath,
  ) {
    return repository.scanCard(
      imagePath,
    );
  }

  Future<void> saveVerifiedCard(
    String imagePath,
    VisitingCardEntity card,
  ) {

    return repository.saveVerifiedCard(
      imagePath,
      card,
    );
  }
}