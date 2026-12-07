// import '../entities/visiting_card_entity.dart';

// abstract class VisitingCardRepository {
//   Future<VisitingCardEntity> scanCard(
//     String imagePath,
//   );
// }

import '../entities/visiting_card_entity.dart';

abstract class VisitingCardRepository {

  Future<VisitingCardEntity> scanCard(
    String imagePath,
  );

  Future<void> saveVerifiedCard(
    String imagePath,
    VisitingCardEntity card,
  );
}