import '../../domain/entities/visiting_card_entity.dart';
import '../../domain/repositories/visiting_card_repository.dart';
import '../datasources/visiting_card_local_data_source.dart';
import '../utils/visiting_card_parser.dart';

class VisitingCardRepositoryImpl
    implements VisitingCardRepository {

  final VisitingCardLocalDataSource dataSource;
  final VisitingCardParser parser;

  VisitingCardRepositoryImpl({
    required this.dataSource,
    required this.parser,
  });

  @override
  Future<VisitingCardEntity> scanCard(
    String imagePath,
  ) async {

    final rawText = await dataSource.extractText(
      imagePath,
    );

    return parser.parse(rawText);
  }
}